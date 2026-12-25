#include "battler_state.h"

#include <algorithm>
#include <cmath>
#include <limits>

namespace hrpg {

namespace {

double read_dictionary_rate(const godot::Dictionary &p_dict, const godot::String &p_key) {
	if (!p_dict.has(p_key)) {
		return 0.0;
	}
	return static_cast<double>(p_dict[p_key]);
}

godot::PackedStringArray erase_string_from_packed(const godot::PackedStringArray &p_arr, const godot::String &p_target) {
	godot::PackedStringArray out;
	for (int64_t i = 0; i < p_arr.size(); ++i) {
		const godot::String val = p_arr[i];
		if (!val.is_empty() && val != p_target) {
			out.push_back(val);
		}
	}
	return out;
}

} // namespace

void BattlerState::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("initialize_from_data", "data", "instance_id", "team"), &BattlerState::initialize_from_data);
	ClassDB::bind_method(D_METHOD("get_source_data"), &BattlerState::get_source_data);
	ClassDB::bind_method(D_METHOD("set_condition_context", "condition_db", "tag_condition_db", "current_turn"), &BattlerState::set_condition_context, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("set_database_context", "status_db", "element_db"), &BattlerState::set_database_context);
	ClassDB::bind_method(D_METHOD("set_equipment_slot_database", "slot_db"), &BattlerState::set_equipment_slot_database);
	ClassDB::bind_method(D_METHOD("get_equipment_slot_database"), &BattlerState::get_equipment_slot_database);
	ClassDB::bind_method(D_METHOD("set_runtime_flags", "flags"), &BattlerState::set_runtime_flags);
	ClassDB::bind_method(D_METHOD("get_runtime_flags"), &BattlerState::get_runtime_flags);
	ClassDB::bind_method(D_METHOD("set_current_turn_context", "current_turn"), &BattlerState::set_current_turn_context);
	ClassDB::bind_method(D_METHOD("prepare_for_battle_start", "instance_id"), &BattlerState::prepare_for_battle_start);
	ClassDB::bind_method(D_METHOD("set_resolved_skills", "skills", "refill_resources"), &BattlerState::set_resolved_skills, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("get_skills"), &BattlerState::get_skills);
	ClassDB::bind_method(D_METHOD("set_extra_learned_skill_ids", "ids"), &BattlerState::set_extra_learned_skill_ids);
	ClassDB::bind_method(D_METHOD("get_extra_learned_skill_ids"), &BattlerState::get_extra_learned_skill_ids);
	ClassDB::bind_method(D_METHOD("set_temp_learned_skill_ids", "ids"), &BattlerState::set_temp_learned_skill_ids);
	ClassDB::bind_method(D_METHOD("get_temp_learned_skill_ids"), &BattlerState::get_temp_learned_skill_ids);
	ClassDB::bind_method(D_METHOD("add_temp_learned_skill_id", "skill_id"), &BattlerState::add_temp_learned_skill_id);
	ClassDB::bind_method(D_METHOD("commit_temp_learned_skills"), &BattlerState::commit_temp_learned_skills);
	ClassDB::bind_method(D_METHOD("clear_temp_learned_skills"), &BattlerState::clear_temp_learned_skills);
	ClassDB::bind_method(D_METHOD("set_captured_skill", "skill_id", "enemy_name"), &BattlerState::set_captured_skill, DEFVAL(godot::String()));
	ClassDB::bind_method(D_METHOD("clear_captured_skill"), &BattlerState::clear_captured_skill);
	ClassDB::bind_method(D_METHOD("get_captured_skill_id"), &BattlerState::get_captured_skill_id);
	ClassDB::bind_method(D_METHOD("get_captured_enemy_name"), &BattlerState::get_captured_enemy_name);
	ClassDB::bind_method(D_METHOD("has_captured_skill"), &BattlerState::has_captured_skill);
	ClassDB::bind_method(D_METHOD("set_forgotten_skill_ids", "ids"), &BattlerState::set_forgotten_skill_ids);
	ClassDB::bind_method(D_METHOD("get_forgotten_skill_ids"), &BattlerState::get_forgotten_skill_ids);
	ClassDB::bind_method(D_METHOD("learn_skill_by_id", "skill_id"), &BattlerState::learn_skill_by_id);
	ClassDB::bind_method(D_METHOD("forget_skill_by_id", "skill_id"), &BattlerState::forget_skill_by_id);
	ClassDB::bind_method(D_METHOD("get_instance_id"), &BattlerState::get_instance_id);
	ClassDB::bind_method(D_METHOD("get_team"), &BattlerState::get_team);
	ClassDB::bind_method(D_METHOD("get_display_name"), &BattlerState::get_display_name);

	ClassDB::bind_method(D_METHOD("get_level"), &BattlerState::get_level);
	ClassDB::bind_method(D_METHOD("get_max_level"), &BattlerState::get_max_level);
	ClassDB::bind_method(D_METHOD("get_experience"), &BattlerState::get_experience);
	ClassDB::bind_method(D_METHOD("get_required_exp_for_next_level"), &BattlerState::get_required_exp_for_next_level);
	ClassDB::bind_method(D_METHOD("is_ally_character"), &BattlerState::is_ally_character);
	ClassDB::bind_method(D_METHOD("gain_experience", "amount"), &BattlerState::gain_experience);
	ClassDB::bind_method(D_METHOD("change_level", "delta", "reset_exp_on_change"), &BattlerState::change_level, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("set_level_direct", "level", "reset_exp_on_change"), &BattlerState::set_level_direct, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("restore_runtime_state", "level", "experience", "hp", "mp", "tp"), &BattlerState::restore_runtime_state);

	ClassDB::bind_method(D_METHOD("get_current_hp"), &BattlerState::get_current_hp);
	ClassDB::bind_method(D_METHOD("get_max_hp"), &BattlerState::get_max_hp);
	ClassDB::bind_method(D_METHOD("get_current_mp"), &BattlerState::get_current_mp);
	ClassDB::bind_method(D_METHOD("get_max_mp"), &BattlerState::get_max_mp);
	ClassDB::bind_method(D_METHOD("get_current_tp"), &BattlerState::get_current_tp);
	ClassDB::bind_method(D_METHOD("get_max_tp"), &BattlerState::get_max_tp);

	ClassDB::bind_method(D_METHOD("get_effective_attack"), &BattlerState::get_effective_attack);
	ClassDB::bind_method(D_METHOD("get_effective_defense"), &BattlerState::get_effective_defense);
	ClassDB::bind_method(D_METHOD("get_effective_magic_attack"), &BattlerState::get_effective_magic_attack);
	ClassDB::bind_method(D_METHOD("get_effective_magic_defense"), &BattlerState::get_effective_magic_defense);
	ClassDB::bind_method(D_METHOD("get_effective_agility"), &BattlerState::get_effective_agility);

	ClassDB::bind_method(D_METHOD("get_effective_custom_stat_1"), &BattlerState::get_effective_custom_stat_1);
	ClassDB::bind_method(D_METHOD("get_effective_custom_stat_2"), &BattlerState::get_effective_custom_stat_2);
	ClassDB::bind_method(D_METHOD("get_effective_custom_stat_3"), &BattlerState::get_effective_custom_stat_3);
	ClassDB::bind_method(D_METHOD("get_effective_custom_stat_4"), &BattlerState::get_effective_custom_stat_4);
	ClassDB::bind_method(D_METHOD("get_effective_custom_stat_5"), &BattlerState::get_effective_custom_stat_5);

	ClassDB::bind_method(D_METHOD("get_effective_hit_rate"), &BattlerState::get_effective_hit_rate);
	ClassDB::bind_method(D_METHOD("get_effective_evasion_rate"), &BattlerState::get_effective_evasion_rate);
	ClassDB::bind_method(D_METHOD("get_effective_critical_rate"), &BattlerState::get_effective_critical_rate);
	ClassDB::bind_method(D_METHOD("get_effective_guard_rate"), &BattlerState::get_effective_guard_rate);

	ClassDB::bind_method(D_METHOD("get_effective_physical_damage_bonus_rate"), &BattlerState::get_effective_physical_damage_bonus_rate);
	ClassDB::bind_method(D_METHOD("get_effective_magic_damage_bonus_rate"), &BattlerState::get_effective_magic_damage_bonus_rate);
	ClassDB::bind_method(D_METHOD("get_effective_heal_bonus_rate"), &BattlerState::get_effective_heal_bonus_rate);
	ClassDB::bind_method(D_METHOD("get_effective_item_effect_rate"), &BattlerState::get_effective_item_effect_rate);
	ClassDB::bind_method(D_METHOD("get_effective_hp_cost_reduction_rate"), &BattlerState::get_effective_hp_cost_reduction_rate);
	ClassDB::bind_method(D_METHOD("get_effective_hp_cost_reduction_rate_for_tags", "skill_tags"), &BattlerState::get_effective_hp_cost_reduction_rate_for_tags);
	ClassDB::bind_method(D_METHOD("get_effective_mp_cost_reduction_rate"), &BattlerState::get_effective_mp_cost_reduction_rate);
	ClassDB::bind_method(D_METHOD("get_effective_tp_charge_rate"), &BattlerState::get_effective_tp_charge_rate);
	ClassDB::bind_method(D_METHOD("get_effective_target_weight"), &BattlerState::get_effective_target_weight);
	ClassDB::bind_method(D_METHOD("get_effective_mp_cost", "base_mp_cost"), &BattlerState::get_effective_mp_cost);

	ClassDB::bind_method(D_METHOD("get_effective_action_priority"), &BattlerState::get_effective_action_priority);
	ClassDB::bind_method(D_METHOD("get_extra_skill_activations", "skill_type"), &BattlerState::get_extra_skill_activations);
	ClassDB::bind_method(D_METHOD("get_effective_physical_damage_reduction_rate"), &BattlerState::get_effective_physical_damage_reduction_rate);
	ClassDB::bind_method(D_METHOD("get_effective_magic_damage_reduction_rate"), &BattlerState::get_effective_magic_damage_reduction_rate);
	ClassDB::bind_method(D_METHOD("get_effective_critical_nullify_rate"), &BattlerState::get_effective_critical_nullify_rate);
	ClassDB::bind_method(D_METHOD("get_effective_inflict_status_turn_bonus"), &BattlerState::get_effective_inflict_status_turn_bonus);
	ClassDB::bind_method(D_METHOD("get_effective_receive_status_turn_reduction"), &BattlerState::get_effective_receive_status_turn_reduction);
	ClassDB::bind_method(D_METHOD("get_effective_physical_damage_reflect_rate"), &BattlerState::get_effective_physical_damage_reflect_rate);
	ClassDB::bind_method(D_METHOD("get_effective_magic_damage_reflect_rate"), &BattlerState::get_effective_magic_damage_reflect_rate);
	ClassDB::bind_method(D_METHOD("get_ignore_weapon_evasion"), &BattlerState::get_ignore_weapon_evasion);
	ClassDB::bind_method(D_METHOD("get_ignore_weapon_guard"), &BattlerState::get_ignore_weapon_guard);
	ClassDB::bind_method(D_METHOD("get_effective_physical_skill_reflect_rate"), &BattlerState::get_effective_physical_skill_reflect_rate);
	ClassDB::bind_method(D_METHOD("get_effective_magic_skill_reflect_rate"), &BattlerState::get_effective_magic_skill_reflect_rate);

	ClassDB::bind_method(D_METHOD("get_element_resistance", "element_id"), &BattlerState::get_element_resistance);
	ClassDB::bind_method(D_METHOD("get_element_resistance_ex", "element_id", "absorb_priority"), &BattlerState::get_element_resistance_ex);
	ClassDB::bind_method(D_METHOD("get_element_damage_multiplier", "element_id"), &BattlerState::get_element_damage_multiplier);
	ClassDB::bind_method(D_METHOD("get_element_damage_multiplier_ex", "element_id", "absorb_priority"), &BattlerState::get_element_damage_multiplier_ex);
	ClassDB::bind_method(D_METHOD("get_element_power_bonus", "element_id"), &BattlerState::get_element_power_bonus);
	ClassDB::bind_method(D_METHOD("get_status_resistance", "status_id"), &BattlerState::get_status_resistance);
	ClassDB::bind_method(D_METHOD("get_effective_element_weakness_reduction_rate"), &BattlerState::get_effective_element_weakness_reduction_rate);

	ClassDB::bind_method(D_METHOD("get_effective_skill_tags"), &BattlerState::get_effective_skill_tags);
	ClassDB::bind_method(D_METHOD("has_skill_tag", "tag"), &BattlerState::has_skill_tag);
	ClassDB::bind_method(D_METHOD("get_equipment_tags"), &BattlerState::get_equipment_tags);
	ClassDB::bind_method(D_METHOD("has_equipment_tag", "tag"), &BattlerState::has_equipment_tag);
	ClassDB::bind_method(D_METHOD("get_attack_element_ids"), &BattlerState::get_attack_element_ids);
	ClassDB::bind_method(D_METHOD("get_attack_status_inflicts"), &BattlerState::get_attack_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_effective_reward_exp"), &BattlerState::get_effective_reward_exp);
	ClassDB::bind_method(D_METHOD("get_effective_reward_gold"), &BattlerState::get_effective_reward_gold);
	ClassDB::bind_method(D_METHOD("get_effective_exp_gain_bonus_rate"), &BattlerState::get_effective_exp_gain_bonus_rate);
	ClassDB::bind_method(D_METHOD("get_effective_gold_gain_bonus_rate"), &BattlerState::get_effective_gold_gain_bonus_rate);
	ClassDB::bind_method(D_METHOD("get_effective_steal_bonus_count"), &BattlerState::get_effective_steal_bonus_count);
	ClassDB::bind_method(D_METHOD("get_effective_steal_bonus_rate"), &BattlerState::get_effective_steal_bonus_rate);

	ClassDB::bind_method(D_METHOD("add_equipment_profile", "profile"), &BattlerState::add_equipment_profile);
	ClassDB::bind_method(D_METHOD("clear_equipment_profiles"), &BattlerState::clear_equipment_profiles);
	ClassDB::bind_method(D_METHOD("add_or_refresh_status_effect", "status", "turns", "just_applied"), &BattlerState::add_or_refresh_status_effect, DEFVAL(false));
	ClassDB::bind_method(
			D_METHOD("add_or_refresh_status_effect_ex", "status", "turns", "just_applied", "snapshot_target_stat", "snapshot_value"),
			&BattlerState::add_or_refresh_status_effect_ex,
			DEFVAL(false),
			DEFVAL(static_cast<int32_t>(DEP_STAT_NONE)),
			DEFVAL(0.0));
	ClassDB::bind_method(
			D_METHOD("add_or_refresh_status_effect_snapshots_array", "status", "turns", "just_applied", "snapshots"),
			&BattlerState::add_or_refresh_status_effect_snapshots_array,
			DEFVAL(false));
	ClassDB::bind_method(D_METHOD("add_permanent_stat_bonus", "dep_stat", "delta"), &BattlerState::add_permanent_stat_bonus);
	ClassDB::bind_method(D_METHOD("get_permanent_stat_bonus", "dep_stat"), &BattlerState::get_permanent_stat_bonus);
	ClassDB::bind_method(D_METHOD("get_permanent_stat_bonuses_for_save"), &BattlerState::get_permanent_stat_bonuses_for_save);
	ClassDB::bind_method(D_METHOD("restore_permanent_stat_bonuses", "dict"), &BattlerState::restore_permanent_stat_bonuses);
	ClassDB::bind_static_method("BattlerState", D_METHOD("get_dependent_stat_display_name", "dep_stat"), &BattlerState::get_dependent_stat_display_name);
	ClassDB::bind_method(D_METHOD("has_status_effect", "status_id"), &BattlerState::has_status_effect);
	ClassDB::bind_method(D_METHOD("remove_status_effect", "status_id"), &BattlerState::remove_status_effect);
	ClassDB::bind_method(D_METHOD("get_skill_remaining_cooldown", "skill"), &BattlerState::get_skill_remaining_cooldown);
	ClassDB::bind_method(D_METHOD("get_skill_remaining_battle_cooldown", "skill"), &BattlerState::get_skill_remaining_battle_cooldown);
	ClassDB::bind_method(D_METHOD("tick_battle_cooldowns_on_battle_end"), &BattlerState::tick_battle_cooldowns_on_battle_end);
	ClassDB::bind_method(D_METHOD("get_battle_cooldowns_for_save"), &BattlerState::get_battle_cooldowns_for_save);
	ClassDB::bind_method(D_METHOD("restore_battle_cooldowns", "dict"), &BattlerState::restore_battle_cooldowns);
	ClassDB::bind_method(D_METHOD("can_use_skill", "skill"), &BattlerState::can_use_skill);
	ClassDB::bind_method(D_METHOD("get_effective_skill_hp_cost", "skill"), &BattlerState::get_effective_skill_hp_cost);
	ClassDB::bind_method(D_METHOD("get_effective_skill_gold_cost", "skill", "current_gold"), &BattlerState::get_effective_skill_gold_cost);
	ClassDB::bind_method(D_METHOD("get_effective_skill_var_cost", "skill", "current_var"), &BattlerState::get_effective_skill_var_cost);
	ClassDB::bind_method(D_METHOD("get_effective_skill_mp_cost", "skill"), &BattlerState::get_effective_skill_mp_cost);
	ClassDB::bind_method(D_METHOD("get_effective_skill_tp_cost", "skill"), &BattlerState::get_effective_skill_tp_cost);
	ClassDB::bind_method(D_METHOD("get_effective_auto_action_cancel_rate"), &BattlerState::get_effective_auto_action_cancel_rate);
	ClassDB::bind_method(D_METHOD("is_metal_body"), &BattlerState::is_metal_body);
	ClassDB::bind_method(D_METHOD("get_effective_metal_bonus_damage"), &BattlerState::get_effective_metal_bonus_damage);
	ClassDB::bind_method(D_METHOD("get_effective_encounter_reduction_rate"), &BattlerState::get_effective_encounter_reduction_rate);
	ClassDB::bind_method(D_METHOD("get_effective_full_heal_block_resistance"), &BattlerState::get_effective_full_heal_block_resistance);
	ClassDB::bind_method(D_METHOD("get_effective_shield_damage_resistance"), &BattlerState::get_effective_shield_damage_resistance);
	ClassDB::bind_method(D_METHOD("get_effective_surprise_reduction_rate"), &BattlerState::get_effective_surprise_reduction_rate);
	ClassDB::bind_method(D_METHOD("get_effective_preemptive_bonus_rate"), &BattlerState::get_effective_preemptive_bonus_rate);
	ClassDB::bind_method(D_METHOD("has_disable_shield_reduction_status"), &BattlerState::has_disable_shield_reduction_status);
	ClassDB::bind_method(D_METHOD("get_stolen_gold_amount"), &BattlerState::get_stolen_gold_amount);
	ClassDB::bind_method(D_METHOD("get_current_shield"), &BattlerState::get_current_shield);
	ClassDB::bind_method(D_METHOD("get_max_shield"), &BattlerState::get_max_shield);
	ClassDB::bind_method(D_METHOD("get_full_heal_block_threshold"), &BattlerState::get_full_heal_block_threshold);
	ClassDB::bind_method(D_METHOD("get_full_heal_turn_counter"), &BattlerState::get_full_heal_turn_counter);
	ClassDB::bind_method(D_METHOD("get_full_heal_block_damage_accum"), &BattlerState::get_full_heal_block_damage_accum);
	ClassDB::bind_method(D_METHOD("get_max_ep"), &BattlerState::get_max_ep);
	ClassDB::bind_method(D_METHOD("get_used_ep"), &BattlerState::get_used_ep);
	ClassDB::bind_method(D_METHOD("get_remaining_ep"), &BattlerState::get_remaining_ep);
	ClassDB::bind_method(D_METHOD("get_unlocked_weapon_slot_ids", "exclude_slot_id"), &BattlerState::get_unlocked_weapon_slot_ids, DEFVAL(godot::String()));
	ClassDB::bind_method(D_METHOD("is_passive_skill_active", "skill"), &BattlerState::is_passive_skill_active);
	ClassDB::bind_method(D_METHOD("is_equip_condition_met", "equipment"), &BattlerState::is_equip_condition_met);
	ClassDB::bind_method(D_METHOD("can_equip", "slot_id", "equipment"), &BattlerState::can_equip);
	ClassDB::bind_method(D_METHOD("equip_item", "slot_id", "equipment"), &BattlerState::equip_item);
	ClassDB::bind_method(D_METHOD("unequip_slot", "slot_id"), &BattlerState::unequip_slot);
	ClassDB::bind_method(D_METHOD("clear_equipped_items"), &BattlerState::clear_equipped_items);
	ClassDB::bind_method(D_METHOD("get_equipped_items"), &BattlerState::get_equipped_items);
	ClassDB::bind_method(D_METHOD("get_equipped_weapon_count"), &BattlerState::get_equipped_weapon_count);
	ClassDB::bind_method(D_METHOD("get_equipment_granted_skill_ids"), &BattlerState::get_equipment_granted_skill_ids);

	ClassDB::bind_method(
			D_METHOD("apply_modifier", "id", "display_name", "stat_type", "multiplier", "flat_bonus", "duration", "just_applied", "flat_rate_bonus"),
			&BattlerState::apply_modifier,
			DEFVAL(false),
			DEFVAL(0.0));
	ClassDB::bind_method(D_METHOD("remove_modifier", "modifier_id"), &BattlerState::remove_modifier);
	ClassDB::bind_method(D_METHOD("clear_modifiers"), &BattlerState::clear_modifiers);
	ClassDB::bind_method(D_METHOD("get_active_modifiers", "include_hidden"), &BattlerState::get_active_modifiers, DEFVAL(false));
	ClassDB::bind_method(D_METHOD("remove_statuses_on_map_move"), &BattlerState::remove_statuses_on_map_move);
	ClassDB::bind_method(D_METHOD("remove_statuses_on_battle_end"), &BattlerState::remove_statuses_on_battle_end);

	ClassDB::bind_method(D_METHOD("is_alive"), &BattlerState::is_alive);
	ClassDB::bind_method(D_METHOD("is_escaped"), &BattlerState::is_escaped);
	ClassDB::bind_method(D_METHOD("is_knocked_out"), &BattlerState::is_knocked_out);
	ClassDB::bind_method(D_METHOD("get_reward_multiplier"), &BattlerState::get_reward_multiplier);
	ClassDB::bind_method(D_METHOD("get_exp_reward_multiplier"), &BattlerState::get_exp_reward_multiplier);
	ClassDB::bind_method(D_METHOD("get_gold_reward_multiplier"), &BattlerState::get_gold_reward_multiplier);
	ClassDB::bind_method(D_METHOD("is_drop_disabled"), &BattlerState::is_drop_disabled);
	ClassDB::bind_method(D_METHOD("is_steal_disabled"), &BattlerState::is_steal_disabled);
	ClassDB::bind_method(D_METHOD("is_item_morph_disabled"), &BattlerState::is_item_morph_disabled);
	ClassDB::bind_method(D_METHOD("get_has_been_stolen"), &BattlerState::get_has_been_stolen);
	ClassDB::bind_method(D_METHOD("set_troop_slot_index", "slot_index"), &BattlerState::set_troop_slot_index);
	ClassDB::bind_method(D_METHOD("get_troop_slot_index"), &BattlerState::get_troop_slot_index);
	ClassDB::bind_method(D_METHOD("is_invincible"), &BattlerState::is_invincible);
	ClassDB::bind_method(D_METHOD("is_in_wipe_state"), &BattlerState::is_in_wipe_state);
	ClassDB::bind_method(D_METHOD("is_defeated_or_wiped"), &BattlerState::is_defeated_or_wiped);
	ClassDB::bind_method(D_METHOD("is_effective_guarding"), &BattlerState::is_effective_guarding);
	ClassDB::bind_method(D_METHOD("get_effective_evasion_coefficient", "damage_type"), &BattlerState::get_effective_evasion_coefficient);
	ClassDB::bind_method(D_METHOD("get_is_guarding"), &BattlerState::get_is_guarding);
	ClassDB::bind_method(D_METHOD("get_has_acted_this_turn"), &BattlerState::get_has_acted_this_turn);
	ClassDB::bind_method(D_METHOD("get_atb_gauge"), &BattlerState::get_atb_gauge);
	ClassDB::bind_method(D_METHOD("get_atb_ratio"), &BattlerState::get_atb_ratio);
	ClassDB::bind_method(D_METHOD("is_atb_ready"), &BattlerState::is_atb_ready);
	ClassDB::bind_method(D_METHOD("can_pay_cost", "mp_cost", "tp_cost"), &BattlerState::can_pay_cost);
	ClassDB::bind_method(D_METHOD("full_recover"), &BattlerState::full_recover);
	ClassDB::bind_method(D_METHOD("change_hp_by_event", "delta", "allow_knockout"), &BattlerState::change_hp_by_event, DEFVAL(false));
	ClassDB::bind_method(D_METHOD("change_mp_by_event", "delta"), &BattlerState::change_mp_by_event);
	ClassDB::bind_method(D_METHOD("change_tp_by_event", "delta"), &BattlerState::change_tp_by_event);
	ClassDB::bind_method(D_METHOD("get_active_status_effects_for_save"), &BattlerState::get_active_status_effects_for_save);
	ClassDB::bind_method(D_METHOD("apply_damage", "amount"), &BattlerState::apply_damage);
	ClassDB::bind_method(D_METHOD("apply_heal", "amount"), &BattlerState::apply_heal);
	ClassDB::bind_method(D_METHOD("apply_heal_ex", "amount", "allow_overheal"), &BattlerState::apply_heal_ex);
	ClassDB::bind_method(D_METHOD("revive", "hp_amount"), &BattlerState::revive);
	ClassDB::bind_method(D_METHOD("apply_mp_change", "delta"), &BattlerState::apply_mp_change);
	ClassDB::bind_method(D_METHOD("apply_mp_change_ex", "delta", "allow_overheal"), &BattlerState::apply_mp_change_ex);
	ClassDB::bind_method(D_METHOD("apply_tp_change", "delta"), &BattlerState::apply_tp_change);
	ClassDB::bind_method(D_METHOD("apply_tp_change_ex", "delta", "allow_overheal"), &BattlerState::apply_tp_change_ex);
	ClassDB::bind_method(D_METHOD("consume_hp", "amount"), &BattlerState::consume_hp);
	ClassDB::bind_method(D_METHOD("consume_mp", "amount"), &BattlerState::consume_mp);
	ClassDB::bind_method(D_METHOD("consume_tp", "amount"), &BattlerState::consume_tp);
	ClassDB::bind_method(D_METHOD("add_tp", "amount"), &BattlerState::add_tp);
	ClassDB::bind_method(D_METHOD("to_snapshot_dictionary"), &BattlerState::to_snapshot_dictionary);
}

int32_t BattlerState::compute_leveled_value(int32_t p_base_value, double p_growth_per_level) const {
	const int32_t level_diff = std::max(0, current_level - 1);
	const double grown = static_cast<double>(p_base_value) + p_growth_per_level * static_cast<double>(level_diff);
	return static_cast<int32_t>(std::lround(grown));
}

int32_t BattlerState::apply_stat_modifiers(
		int32_t p_base_value,
		int32_t p_stat_type,
		double p_profile_rate_sum,
		int32_t p_profile_flat_sum,
		int32_t p_min_value) const {
	std::vector<StatModifierEntry> modifiers;
	if (p_profile_rate_sum != 0.0 || p_profile_flat_sum != 0) {
		modifiers.emplace_back(p_profile_rate_sum, static_cast<double>(p_profile_flat_sum));
	}

	for (const auto &mod : active_modifiers) {
		if (mod.stat_type == p_stat_type && mod.remaining_turns > 0) {
			if (mod.multiplier != 1.0) {
				modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
			}
			if (mod.flat_bonus != 0) {
				modifiers.push_back(StatModifierEntry::from_flat(static_cast<double>(mod.flat_bonus)));
			}
		}
	}

	const StatCalculationResult calc = StatResistanceCalculator::calculate_stat_phases(
			static_cast<double>(p_base_value),
			modifiers,
			static_cast<double>(p_min_value));
	return std::max(p_min_value, static_cast<int32_t>(std::lround(calc.final_value)));
}

double BattlerState::apply_rate_modifiers(
		double p_base_rate,
		int32_t p_stat_type,
		double p_profile_ratio_sum,
		double p_profile_flat_sum,
		double p_min_value,
		double p_max_value) const {
	std::vector<StatModifierEntry> modifiers;
	if (p_profile_ratio_sum != 0.0 || p_profile_flat_sum != 0.0) {
		modifiers.emplace_back(p_profile_ratio_sum, p_profile_flat_sum);
	}

	for (const auto &mod : active_modifiers) {
		if (mod.stat_type == p_stat_type && mod.remaining_turns > 0) {
			if (mod.multiplier != 1.0) {
				modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
			}
			if (mod.flat_rate_bonus != 0.0) {
				modifiers.push_back(StatModifierEntry::from_flat(mod.flat_rate_bonus));
			}
		}
	}

	return StatResistanceCalculator::calculate_stat_phases(
			p_base_rate,
			modifiers,
			p_min_value,
			p_max_value).final_value;
}

std::vector<BattlerState::PrioritizedProfile> BattlerState::collect_sorted_profiles() const {
	if (weapon_filter_active) {
		return collect_sorted_profiles_internal(false, active_weapon_filter);
	}
	return collect_sorted_profiles_internal(true, godot::Ref<EquipmentData>());
}

std::vector<BattlerState::PrioritizedProfile> BattlerState::collect_sorted_profiles_internal(
		bool p_include_all_weapons,
		const godot::Ref<EquipmentData> &p_only_weapon) const {
	std::vector<PrioritizedProfile> result;

	// 1. 通常付与中の状態異常（効果優先度付き）
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid()) {
			const godot::Ref<StatModifierProfile> profile = status.data->get_stat_changes();
			if (profile.is_valid()) {
				result.push_back({ status.data->get_effect_priority(), profile });
			}
		}
	}

	// 2. パッシブ・装備による動的自動付与状態（条件合致中は永続、効果優先度付き）
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		if (!st.is_valid()) {
			continue;
		}
		// 同一IDがすでに通常状態異常に含まれている場合は二重適用しない
		bool already_in_active = false;
		for (const auto &as : active_status_effects) {
			if (as.remaining_turns != 0 && as.data.is_valid() && as.data->get_status_id() == st->get_status_id()) {
				already_in_active = true;
				break;
			}
		}
		if (already_in_active) {
			continue;
		}
		const godot::Ref<StatModifierProfile> profile = st->get_stat_changes();
		if (profile.is_valid()) {
			result.push_back({ st->get_effect_priority(), profile });
		}
	}

	// 3. 装備アイテム・補助装備プロファイル（優先度0・スロット定義順）
	// 武器連撃フィルタ時は、防具のみを装備から収集し、現在連撃対象の武器1個のみを加算する
	const auto ordered_equips = get_ordered_equipped_entries();
	for (const auto &kv : ordered_equips) {
		if (!kv.second.is_valid()) {
			continue;
		}
		if (!p_include_all_weapons && kv.second->get_equipment_category() == EQUIPMENT_CATEGORY_WEAPON) {
			continue;
		}
		const godot::Ref<StatModifierProfile> profile = kv.second->get_stat_changes();
		if (profile.is_valid()) {
			result.push_back({ 0, profile });
		}
	}
	if (!p_include_all_weapons && p_only_weapon.is_valid()) {
		const godot::Ref<StatModifierProfile> profile = p_only_weapon->get_stat_changes();
		if (profile.is_valid()) {
			result.push_back({ 0, profile });
		}
	}
	for (const auto &profile : equipment_profiles) {
		if (profile.is_valid()) {
			result.push_back({ 0, profile });
		}
	}

	// 4. 習得中の有効なパッシブスキル（効果優先度付き）
	for (int64_t i = 0; i < resolved_skills.size(); ++i) {
		const godot::Ref<SkillData> skill = resolved_skills[i];
		if (skill.is_valid() && skill->get_action_type() == ACTION_TYPE_PASSIVE && is_passive_skill_active(skill)) {
			const godot::Ref<StatModifierProfile> profile = skill->get_stat_changes();
			if (profile.is_valid()) {
				result.push_back({ skill->get_effect_priority(), profile });
			}
		}
	}

	// 効果優先度が高い順に安定ソート（パッシブ・状態異常・装備を統合）
	std::stable_sort(result.begin(), result.end(), [](const PrioritizedProfile &a, const PrioritizedProfile &b) {
		return a.priority > b.priority;
	});
	return result;
}

void BattlerState::clamp_resources_to_max(bool p_preserve_overheal) {
	if (is_alive()) {
		if (p_preserve_overheal) {
			current_hp = std::max(1, current_hp);
		} else {
			current_hp = std::clamp(current_hp, 1, get_max_hp());
		}
	} else {
		current_hp = 0;
	}
	if (p_preserve_overheal) {
		current_mp = std::max(0, current_mp);
		current_tp = std::max(0.0, current_tp);
	} else {
		current_mp = std::clamp(current_mp, 0, get_max_mp());
		current_tp = std::clamp(current_tp, 0.0, static_cast<double>(get_max_tp()));
	}
}

void BattlerState::initialize_from_data(const godot::Ref<BattlerData> &p_data, int32_t p_instance_id, int32_t p_team) {
	source_data = p_data;
	resolved_skills.clear();
	extra_learned_skill_ids.clear();
	forgotten_skill_ids.clear();
	instance_id = p_instance_id;
	team = p_team;
	active_modifiers.clear();
	active_status_effects.clear();
	equipped_items.clear();
	equipped_slot_order.clear();
	equipment_profiles.clear();
	skill_cooldowns.clear();
	tag_cooldowns.clear();
	skill_battle_cooldowns.clear();
	tag_battle_cooldowns.clear();
	stolen_gold_amount = 0;
	full_heal_turn_counter = 0;
	full_heal_block_damage_accum = 0.0;
	max_shield = (team == BATTLE_TEAM_ENEMY && source_data.is_valid()) ? std::max(0, source_data->get_enemy_shield_max()) : 0;
	current_shield = max_shield;

	if (source_data.is_valid()) {
		const bool ally = (team == BATTLE_TEAM_PLAYER) || source_data->get_is_ally();
		if (ally) {
			const int32_t max_lv = std::max(1, source_data->get_max_level());
			const int32_t init_lv = std::clamp(source_data->get_initial_level(), 1, max_lv);
			current_level = std::clamp(std::max(init_lv, source_data->get_level()), 1, max_lv);
			current_experience = source_data->get_experience();
		} else {
			current_level = std::max(1, source_data->get_level());
			current_experience = 0;
		}
		resolved_skills = source_data->get_skills();
		current_hp = get_max_hp();
		current_mp = get_max_mp();
		current_tp = std::clamp(static_cast<double>(source_data->get_initial_tp()), 0.0, static_cast<double>(source_data->get_max_tp()));
	} else {
		current_level = 1;
		current_experience = 0;
		current_hp = 1;
		current_mp = 0;
		current_tp = 0.0;
	}

	atb_gauge = 0.0;
	is_guarding = false;
	has_acted_this_turn = false;
	escaped_from_battle = false;
	reward_multiplier = 1.0;
	exp_reward_multiplier = 1.0;
	gold_reward_multiplier = 1.0;
	drop_disabled = false;
	steal_disabled = false;
	item_morph_disabled = false;
	has_been_stolen = false;
	temp_learned_skill_ids.clear();
	captured_skill_id = godot::String();
	captured_enemy_name = godot::String();
}

godot::Ref<BattlerData> BattlerState::get_source_data() const { return source_data; }

void BattlerState::set_condition_context(
		const godot::Ref<ConditionDatabase> &p_cond_db,
		const godot::Ref<TagConditionDatabase> &p_tag_db,
		int32_t p_current_turn) {
	condition_db_ctx = p_cond_db;
	tag_condition_db_ctx = p_tag_db;
	current_turn_ctx = std::max(1, p_current_turn);
}

void BattlerState::set_database_context(
		const godot::Ref<StatusEffectDatabase> &p_status_db,
		const godot::Ref<ElementDatabase> &p_element_db) {
	status_effect_db_ctx = p_status_db;
	element_db_ctx = p_element_db;
}

void BattlerState::set_equipment_slot_database(const godot::Ref<EquipmentSlotDatabase> &p_slot_db) {
	equipment_slot_db_ctx = p_slot_db;
}

godot::Ref<EquipmentSlotDatabase> BattlerState::get_equipment_slot_database() const {
	return equipment_slot_db_ctx;
}

std::vector<std::pair<std::string, godot::Ref<EquipmentData>>> BattlerState::get_ordered_equipped_entries() const {
	std::vector<std::pair<std::string, godot::Ref<EquipmentData>>> ordered;
	ordered.reserve(equipped_items.size());
	std::unordered_set<std::string> added_keys;

	auto try_push_slot = [&](const godot::String &p_slot_id) {
		if (p_slot_id.is_empty()) {
			return;
		}
		const std::string key(p_slot_id.utf8().get_data());
		if (added_keys.find(key) != added_keys.end()) {
			return;
		}
		const auto it = equipped_items.find(key);
		if (it != equipped_items.end() && it->second.is_valid()) {
			ordered.emplace_back(key, it->second);
			added_keys.insert(key);
		}
	};

	// 1. 装備箇所DB (EquipmentSlotDatabase) のスロット定義順を最優先
	if (equipment_slot_db_ctx.is_valid()) {
		const godot::TypedArray<EquipmentSlotData> slots = equipment_slot_db_ctx->get_slots();
		for (int64_t i = 0; i < slots.size(); ++i) {
			const godot::Ref<EquipmentSlotData> slot = slots[i];
			if (slot.is_valid()) {
				try_push_slot(slot->get_slot_id());
			}
		}
	}

	// 2. DB未設定時・DB未登録スロットのフォールバック（バトラー武器スロット定義順 -> 装着順）
	if (source_data.is_valid()) {
		const godot::PackedStringArray weapon_slots = source_data->get_weapon_equipable_slot_ids();
		for (int64_t i = 0; i < weapon_slots.size(); ++i) {
			try_push_slot(weapon_slots[i]);
		}
	}
	for (const std::string &slot_key : equipped_slot_order) {
		if (added_keys.find(slot_key) != added_keys.end()) {
			continue;
		}
		const auto it = equipped_items.find(slot_key);
		if (it != equipped_items.end() && it->second.is_valid()) {
			ordered.emplace_back(slot_key, it->second);
			added_keys.insert(slot_key);
		}
	}
	return ordered;
}

void BattlerState::set_runtime_flags(const godot::Dictionary &p_flags) {
	runtime_flags_ctx = p_flags;
}

godot::Dictionary BattlerState::get_runtime_flags() const {
	return runtime_flags_ctx;
}

void BattlerState::set_current_turn_context(int32_t p_current_turn) {
	current_turn_ctx = std::max(1, p_current_turn);
}

bool BattlerState::is_passive_skill_active(const godot::Ref<SkillData> &p_skill) const {
	if (!p_skill.is_valid() || p_skill->get_action_type() != ACTION_TYPE_PASSIVE) {
		return false;
	}
	const godot::String cond_id = p_skill->get_passive_condition_id();
	if (cond_id.is_empty()) {
		return true;
	}
	// パッシブ条件評価中に自分自身や他パッシブを参照して無限再帰するのを防止
	if (is_evaluating_passive_condition) {
		return false;
	}
	if (!condition_db_ctx.is_valid()) {
		return false;
	}
	is_evaluating_passive_condition = true;
	const godot::Dictionary *flags_ptr = runtime_flags_ctx.is_empty() ? nullptr : &runtime_flags_ctx;
	const bool matched = condition_db_ctx->evaluate_condition_raw(
			cond_id,
			this,
			current_turn_ctx,
			tag_condition_db_ctx,
			p_skill->get_skill_tags(),
			flags_ptr);
	is_evaluating_passive_condition = false;
	return matched;
}

bool BattlerState::is_equip_condition_met(const godot::Ref<EquipmentData> &p_equip) const {
	if (!p_equip.is_valid()) {
		return false;
	}
	const godot::String cond_id = p_equip->get_equip_condition_id();
	if (cond_id.is_empty()) {
		return true;
	}
	// 装備条件評価中の無限再帰防止
	if (is_evaluating_equip_condition) {
		return false;
	}
	if (!condition_db_ctx.is_valid()) {
		return false;
	}
	is_evaluating_equip_condition = true;
	// スキルタグ＋装備タグを合成して汎用条件を評価
	const godot::PackedStringArray extra_tags = get_equipment_tags();
	const godot::Dictionary *flags_ptr = runtime_flags_ctx.is_empty() ? nullptr : &runtime_flags_ctx;
	const bool matched = condition_db_ctx->evaluate_condition_raw(
			cond_id,
			this,
			std::max(1, current_turn_ctx),
			tag_condition_db_ctx,
			extra_tags,
			flags_ptr);
	is_evaluating_equip_condition = false;
	return matched;
}

void BattlerState::prepare_for_battle_start(int32_t p_instance_id) {
	instance_id = p_instance_id;
	atb_gauge = 0.0;
	is_guarding = false;
	has_acted_this_turn = false;
	escaped_from_battle = false;
	reward_multiplier = 1.0;
	exp_reward_multiplier = 1.0;
	gold_reward_multiplier = 1.0;
	drop_disabled = false;
	steal_disabled = false;
	item_morph_disabled = false;
	has_been_stolen = false;
	temp_learned_skill_ids.clear();
	active_modifiers.clear();
	skill_cooldowns.clear();
	tag_cooldowns.clear();
	// 戦闘回数クールタイムは戦闘をまたいで維持する
	stolen_gold_amount = 0;
	full_heal_turn_counter = 0;
	full_heal_block_damage_accum = 0.0;
	max_shield = (team == BATTLE_TEAM_ENEMY && source_data.is_valid()) ? std::max(0, source_data->get_enemy_shield_max()) : 0;
	current_shield = max_shield;
	// マップイベントで付与された状態異常も戦闘へ引き継げるよう、無効参照のみ掃除する
	active_status_effects.erase(
			std::remove_if(
					active_status_effects.begin(),
					active_status_effects.end(),
					[](const ActiveStatusEffect &s) {
						return !s.data.is_valid() || s.remaining_turns == 0;
					}),
			active_status_effects.end());
	clamp_resources_to_max(true);
}

void BattlerState::set_resolved_skills(const godot::TypedArray<SkillData> &p_skills, bool p_refill_resources) {
	resolved_skills = p_skills;
	if (p_refill_resources) {
		// パッシブスキルによる最大HP/最大MP補正込みで戦闘開始時リソースを満タン初期化
		current_hp = get_max_hp();
		current_mp = get_max_mp();
		if (source_data.is_valid()) {
			current_tp = std::clamp(static_cast<double>(source_data->get_initial_tp()), 0.0, static_cast<double>(source_data->get_max_tp()));
		}
	} else {
		clamp_resources_to_max();
	}
}

godot::TypedArray<SkillData> BattlerState::get_skills() const {
	if (!resolved_skills.is_empty()) {
		return resolved_skills;
	}
	if (source_data.is_valid()) {
		return source_data->get_skills();
	}
	return godot::TypedArray<SkillData>();
}

void BattlerState::set_extra_learned_skill_ids(const godot::PackedStringArray &p_ids) {
	extra_learned_skill_ids = p_ids;
}

godot::PackedStringArray BattlerState::get_extra_learned_skill_ids() const {
	return extra_learned_skill_ids;
}

void BattlerState::set_temp_learned_skill_ids(const godot::PackedStringArray &p_ids) {
	temp_learned_skill_ids = p_ids;
}

godot::PackedStringArray BattlerState::get_temp_learned_skill_ids() const {
	return temp_learned_skill_ids;
}

bool BattlerState::add_temp_learned_skill_id(const godot::String &p_skill_id) {
	const godot::String sid = p_skill_id.strip_edges();
	if (sid.is_empty()) {
		return false;
	}
	if (temp_learned_skill_ids.has(sid) || extra_learned_skill_ids.has(sid)) {
		return false;
	}
	temp_learned_skill_ids.push_back(sid);
	return true;
}

void BattlerState::commit_temp_learned_skills() {
	for (int64_t i = 0; i < temp_learned_skill_ids.size(); ++i) {
		learn_skill_by_id(temp_learned_skill_ids[i]);
	}
	temp_learned_skill_ids.clear();
}

void BattlerState::clear_temp_learned_skills() {
	temp_learned_skill_ids.clear();
}

void BattlerState::set_captured_skill(const godot::String &p_skill_id, const godot::String &p_enemy_name) {
	captured_skill_id = p_skill_id.strip_edges();
	captured_enemy_name = captured_skill_id.is_empty() ? godot::String() : p_enemy_name.strip_edges();
}

void BattlerState::clear_captured_skill() {
	captured_skill_id = godot::String();
	captured_enemy_name = godot::String();
}

godot::String BattlerState::get_captured_skill_id() const {
	return captured_skill_id;
}

godot::String BattlerState::get_captured_enemy_name() const {
	return captured_enemy_name;
}

bool BattlerState::has_captured_skill() const {
	return !captured_skill_id.is_empty();
}

void BattlerState::set_forgotten_skill_ids(const godot::PackedStringArray &p_ids) {
	forgotten_skill_ids = p_ids;
}

godot::PackedStringArray BattlerState::get_forgotten_skill_ids() const {
	return forgotten_skill_ids;
}

bool BattlerState::learn_skill_by_id(const godot::String &p_skill_id) {
	const godot::String sid = p_skill_id.strip_edges();
	if (sid.is_empty()) {
		return false;
	}
	forgotten_skill_ids = erase_string_from_packed(forgotten_skill_ids, sid);
	if (!extra_learned_skill_ids.has(sid)) {
		extra_learned_skill_ids.push_back(sid);
	}
	return true;
}

bool BattlerState::forget_skill_by_id(const godot::String &p_skill_id) {
	const godot::String sid = p_skill_id.strip_edges();
	if (sid.is_empty()) {
		return false;
	}
	extra_learned_skill_ids = erase_string_from_packed(extra_learned_skill_ids, sid);
	if (!forgotten_skill_ids.has(sid)) {
		forgotten_skill_ids.push_back(sid);
	}
	return true;
}

int32_t BattlerState::get_instance_id() const { return instance_id; }
int32_t BattlerState::get_team() const { return team; }
godot::String BattlerState::get_display_name() const { return source_data.is_valid() ? source_data->get_display_name() : "Unknown"; }

int32_t BattlerState::get_level() const { return current_level; }
int32_t BattlerState::get_max_level() const { return source_data.is_valid() ? source_data->get_max_level() : 99; }
int32_t BattlerState::get_experience() const { return is_ally_character() ? current_experience : 0; }

int64_t BattlerState::get_required_exp_for_next_level() const {
	if (!is_ally_character() || !source_data.is_valid() || current_level >= get_max_level()) {
		return 0;
	}
	return source_data->calculate_required_exp(current_level);
}

bool BattlerState::is_ally_character() const {
	return (team == BATTLE_TEAM_PLAYER) || (source_data.is_valid() && source_data->get_is_ally());
}

int32_t BattlerState::gain_experience(int32_t p_amount) {
	// 経験値は味方側のみ有効
	if (!is_ally_character() || !source_data.is_valid() || p_amount == 0) {
		return 0;
	}
	const int32_t max_lv = get_max_level();
	int64_t exp_acc = static_cast<int64_t>(current_experience) + static_cast<int64_t>(p_amount);

	int32_t levels_gained = 0;
	if (p_amount > 0) {
		while (current_level < max_lv) {
			const int64_t req = source_data->calculate_required_exp(current_level);
			if (exp_acc < req) {
				break;
			}
			exp_acc -= req;
			++current_level;
			++levels_gained;
		}
		if (current_level >= max_lv) {
			exp_acc = 0;
		}
	} else {
		while (exp_acc < 0 && current_level > 1) {
			--current_level;
			exp_acc += source_data->calculate_required_exp(current_level);
			--levels_gained;
		}
		if (exp_acc < 0) {
			exp_acc = 0;
		}
	}
	current_experience = static_cast<int32_t>(std::clamp<int64_t>(exp_acc, 0, std::numeric_limits<int32_t>::max()));

	if (levels_gained != 0) {
		// レベル変動時は新しい最大値に合わせて上限クランプ
		clamp_resources_to_max();
	}
	return levels_gained;
}

int32_t BattlerState::change_level(int32_t p_delta, bool p_reset_exp_on_change) {
	return set_level_direct(current_level + p_delta, p_reset_exp_on_change);
}

int32_t BattlerState::set_level_direct(int32_t p_level, bool p_reset_exp_on_change) {
	if (!source_data.is_valid()) {
		return 0;
	}
	const int32_t prev_level = current_level;
	const int32_t next_level = std::clamp(p_level, 1, get_max_level());
	current_level = next_level;
	if (next_level != prev_level) {
		if (p_reset_exp_on_change || next_level >= get_max_level()) {
			current_experience = 0;
		}
		clamp_resources_to_max();
	}
	return next_level - prev_level;
}

void BattlerState::restore_runtime_state(int32_t p_level, int32_t p_experience, int32_t p_hp, int32_t p_mp, double p_tp) {
	current_level = std::clamp(p_level, 1, get_max_level());
	current_experience = std::max(0, p_experience);
	current_hp = std::clamp(p_hp, 0, get_max_hp());
	current_mp = std::clamp(p_mp, 0, get_max_mp());
	current_tp = std::clamp(p_tp, 0.0, static_cast<double>(get_max_tp()));
}

int32_t BattlerState::get_current_hp() const { return current_hp; }

int32_t BattlerState::get_max_hp() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_max_hp(), source_data->get_max_hp_growth())
			: 1;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_NONE,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_max_hp_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_max_hp_flat(); },
			1,
			DEP_STAT_MAX_HP);
}

int32_t BattlerState::get_current_mp() const { return current_mp; }

int32_t BattlerState::get_max_mp() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_max_mp(), source_data->get_max_mp_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_NONE,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_max_mp_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_max_mp_flat(); },
			0,
			DEP_STAT_MAX_MP);
}

double BattlerState::get_current_tp() const { return current_tp; }
int32_t BattlerState::get_max_tp() const { return source_data.is_valid() ? source_data->get_max_tp() : 0; }

int32_t BattlerState::get_effective_attack() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_attack(), source_data->get_attack_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_ATTACK,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_attack_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_attack_flat(); },
			0,
			DEP_STAT_ATTACK);
}

int32_t BattlerState::get_effective_defense() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_defense(), source_data->get_defense_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_DEFENSE,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_defense_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_defense_flat(); },
			0,
			DEP_STAT_DEFENSE);
}

int32_t BattlerState::get_effective_magic_attack() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_magic_attack(), source_data->get_magic_attack_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_MAGIC_ATTACK,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_magic_attack_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_magic_attack_flat(); },
			0,
			DEP_STAT_MAGIC_ATTACK);
}

int32_t BattlerState::get_effective_magic_defense() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_magic_defense(), source_data->get_magic_defense_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_MAGIC_DEFENSE,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_magic_defense_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_magic_defense_flat(); },
			0,
			DEP_STAT_MAGIC_DEFENSE);
}

int32_t BattlerState::get_effective_agility() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_agility(), source_data->get_agility_growth())
			: 1;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_AGILITY,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_agility_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_agility_flat(); },
			1,
			DEP_STAT_AGILITY);
}

int32_t BattlerState::get_effective_custom_stat_1() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_custom_stat_1(), source_data->get_custom_stat_1_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_CUSTOM_1,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_1_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_1_flat(); },
			std::numeric_limits<int32_t>::min(),
			DEP_STAT_CUSTOM_1);
}

int32_t BattlerState::get_effective_custom_stat_2() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_custom_stat_2(), source_data->get_custom_stat_2_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_CUSTOM_2,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_2_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_2_flat(); },
			std::numeric_limits<int32_t>::min(),
			DEP_STAT_CUSTOM_2);
}

int32_t BattlerState::get_effective_custom_stat_3() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_custom_stat_3(), source_data->get_custom_stat_3_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_CUSTOM_3,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_3_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_3_flat(); },
			std::numeric_limits<int32_t>::min(),
			DEP_STAT_CUSTOM_3);
}

int32_t BattlerState::get_effective_custom_stat_4() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_custom_stat_4(), source_data->get_custom_stat_4_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_CUSTOM_4,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_4_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_4_flat(); },
			std::numeric_limits<int32_t>::min(),
			DEP_STAT_CUSTOM_4);
}

int32_t BattlerState::get_effective_custom_stat_5() const {
	const int32_t base = source_data.is_valid()
			? compute_leveled_value(source_data->get_custom_stat_5(), source_data->get_custom_stat_5_growth())
			: 0;
	return compute_prioritized_stat(
			base,
			STAT_TYPE_CUSTOM_5,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_5_rate(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_custom_stat_5_flat(); },
			std::numeric_limits<int32_t>::min(),
			DEP_STAT_CUSTOM_5);
}

double BattlerState::get_effective_hit_rate() const {
	const double base = source_data.is_valid() ? source_data->get_hit_rate() : 0.95;
	return compute_prioritized_rate(
			base,
			STAT_TYPE_HIT_RATE,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_hit_rate_ratio(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_hit_rate_flat(); },
			0.0,
			2.0);
}

double BattlerState::get_effective_evasion_rate() const {
	const double base = source_data.is_valid() ? source_data->get_evasion_rate() : 0.05;
	return compute_prioritized_rate(
			base,
			STAT_TYPE_EVASION_RATE,
			[](const godot::Ref<StatModifierProfile> &) { return 0.0; },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_evasion_rate_flat(); },
			0.0,
			0.95);
}

double BattlerState::get_effective_critical_rate() const {
	const double base = source_data.is_valid() ? source_data->get_critical_rate() : 0.05;
	return compute_prioritized_rate(
			base,
			STAT_TYPE_CRITICAL_RATE,
			[](const godot::Ref<StatModifierProfile> &) { return 0.0; },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_critical_rate_flat(); },
			0.0,
			1.0);
}

double BattlerState::get_effective_guard_rate() const {
	const double base = source_data.is_valid() ? source_data->get_guard_rate() : 0.05;
	return compute_prioritized_rate(
			base,
			STAT_TYPE_GUARD_RATE,
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_guard_rate_ratio(); },
			[](const godot::Ref<StatModifierProfile> &p) { return p->get_guard_rate_flat(); },
			0.0,
			1.0);
}

double BattlerState::get_effective_physical_damage_bonus_rate() const {
	std::vector<StatModifierEntry> modifiers;
	if (source_data.is_valid() && source_data->get_physical_damage_bonus_rate() != 0.0) {
		modifiers.push_back(StatModifierEntry::from_rate(source_data->get_physical_damage_bonus_rate()));
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double r = p->get_physical_damage_bonus_rate();
		if (r != 0.0) {
			modifiers.push_back(StatModifierEntry::from_rate(r));
		}
	});
	for (const auto &mod : active_modifiers) {
		if (mod.stat_type == STAT_TYPE_PHYSICAL_DAMAGE_BONUS_RATE && mod.remaining_turns > 0) {
			if (mod.multiplier != 1.0) {
				modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
			}
			if (mod.flat_rate_bonus != 0.0) {
				modifiers.push_back(StatModifierEntry::from_flat(mod.flat_rate_bonus));
			}
		}
	}
	const double effective_mult = StatResistanceCalculator::calculate_stat_phases(1.0, modifiers, 0.1, 11.0).final_value;
	return std::clamp(effective_mult - 1.0, -0.9, 10.0);
}

double BattlerState::get_effective_magic_damage_bonus_rate() const {
	std::vector<StatModifierEntry> modifiers;
	if (source_data.is_valid() && source_data->get_magic_damage_bonus_rate() != 0.0) {
		modifiers.push_back(StatModifierEntry::from_rate(source_data->get_magic_damage_bonus_rate()));
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double r = p->get_magic_damage_bonus_rate();
		if (r != 0.0) {
			modifiers.push_back(StatModifierEntry::from_rate(r));
		}
	});
	for (const auto &mod : active_modifiers) {
		if (mod.stat_type == STAT_TYPE_MAGIC_DAMAGE_BONUS_RATE && mod.remaining_turns > 0) {
			if (mod.multiplier != 1.0) {
				modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
			}
			if (mod.flat_rate_bonus != 0.0) {
				modifiers.push_back(StatModifierEntry::from_flat(mod.flat_rate_bonus));
			}
		}
	}
	const double effective_mult = StatResistanceCalculator::calculate_stat_phases(1.0, modifiers, 0.1, 11.0).final_value;
	return std::clamp(effective_mult - 1.0, -0.9, 10.0);
}

double BattlerState::get_effective_heal_bonus_rate() const {
	std::vector<StatModifierEntry> modifiers;
	if (source_data.is_valid() && source_data->get_heal_bonus_rate() != 0.0) {
		modifiers.push_back(StatModifierEntry::from_rate(source_data->get_heal_bonus_rate()));
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double r = p->get_heal_bonus_rate();
		if (r != 0.0) {
			modifiers.push_back(StatModifierEntry::from_rate(r));
		}
	});
	for (const auto &mod : active_modifiers) {
		if (mod.stat_type == STAT_TYPE_HEAL_BONUS_RATE && mod.remaining_turns > 0) {
			if (mod.multiplier != 1.0) {
				modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
			}
			if (mod.flat_rate_bonus != 0.0) {
				modifiers.push_back(StatModifierEntry::from_flat(mod.flat_rate_bonus));
			}
		}
	}
	const double effective_mult = StatResistanceCalculator::calculate_stat_phases(1.0, modifiers, 0.1, 11.0).final_value;
	return std::clamp(effective_mult - 1.0, -0.9, 10.0);
}

double BattlerState::get_effective_item_effect_rate() const {
	std::vector<StatModifierEntry> modifiers;
	if (source_data.is_valid()) {
		const double base_rate = source_data->get_item_effect_rate();
		if (base_rate != 0.0) {
			modifiers.push_back(StatModifierEntry::from_rate(base_rate));
		}
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double r = p->get_item_effect_bonus_rate();
		if (r != 0.0) {
			modifiers.push_back(StatModifierEntry::from_rate(r));
		}
	});
	for (const auto &mod : active_modifiers) {
		if (mod.stat_type == STAT_TYPE_ITEM_EFFECT_RATE && mod.remaining_turns > 0) {
			if (mod.multiplier != 1.0) {
				modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
			}
			if (mod.flat_rate_bonus != 0.0) {
				modifiers.push_back(StatModifierEntry::from_flat(mod.flat_rate_bonus));
			}
		}
	}
	return StatResistanceCalculator::calculate_stat_phases(1.0, modifiers, 0.0, 10.0).final_value;
}

double BattlerState::get_effective_mp_cost_reduction_rate() const {
	const double base = source_data.is_valid() ? source_data->get_mp_cost_reduction_rate() : 0.0;
	double flat_sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		flat_sum += p->get_mp_cost_reduction_rate();
	});
	return apply_rate_modifiers(base, STAT_TYPE_MP_COST_REDUCTION_RATE, 0.0, flat_sum, 0.0, 1.0);
}

double BattlerState::get_effective_tp_charge_rate() const {
	std::vector<StatModifierEntry> modifiers;
	if (source_data.is_valid()) {
		const double base_rate = source_data->get_tp_charge_rate();
		if (base_rate != 0.0) {
			modifiers.push_back(StatModifierEntry::from_rate(base_rate));
		}
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double r = p->get_tp_charge_bonus_rate();
		if (r != 0.0) {
			modifiers.push_back(StatModifierEntry::from_rate(r));
		}
	});
	for (const auto &mod : active_modifiers) {
		if (mod.stat_type == STAT_TYPE_TP_CHARGE_RATE && mod.remaining_turns > 0) {
			if (mod.multiplier != 1.0) {
				modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
			}
			if (mod.flat_rate_bonus != 0.0) {
				modifiers.push_back(StatModifierEntry::from_flat(mod.flat_rate_bonus));
			}
		}
	}
	return StatResistanceCalculator::calculate_stat_phases(1.0, modifiers, 0.0, 10.0).final_value;
}

double BattlerState::get_effective_target_weight() const {
	std::vector<StatModifierEntry> modifiers;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double r = p->get_target_rate_bonus();
		if (r != 0.0) {
			modifiers.push_back(StatModifierEntry::from_rate(r));
		}
	});
	return StatResistanceCalculator::calculate_stat_phases(1.0, modifiers, 0.05).final_value;
}

static bool matches_cost_reduction_tags(
		const godot::PackedStringArray &p_source_tags,
		const godot::PackedStringArray &p_skill_tags) {
	if (p_source_tags.is_empty()) {
		return true; // 空欄ですべてのスキルに適用
	}
	for (int64_t i = 0; i < p_source_tags.size(); ++i) {
		const godot::String tag = p_source_tags[i];
		if (!tag.is_empty() && p_skill_tags.has(tag)) {
			return true;
		}
	}
	return false;
}

double BattlerState::get_effective_hp_cost_reduction_rate() const {
	return get_effective_hp_cost_reduction_rate_for_tags(godot::PackedStringArray());
}

double BattlerState::get_effective_hp_cost_reduction_rate_for_tags(const godot::PackedStringArray &p_skill_tags) const {
	double base = 0.0;
	if (source_data.is_valid() && matches_cost_reduction_tags(source_data->get_cost_reduction_tags(), p_skill_tags)) {
		base = source_data->get_hp_cost_reduction_rate();
	}
	double flat_sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		if (matches_cost_reduction_tags(p->get_cost_reduction_tags(), p_skill_tags)) {
			flat_sum += p->get_hp_cost_reduction_rate();
		}
	});
	return std::clamp(base + flat_sum, -1.0, 1.0);
}

double BattlerState::get_effective_mp_cost_reduction_rate_for_tags(const godot::PackedStringArray &p_skill_tags) const {
	double base = 0.0;
	if (source_data.is_valid() && matches_cost_reduction_tags(source_data->get_cost_reduction_tags(), p_skill_tags)) {
		base = source_data->get_mp_cost_reduction_rate();
	}
	double flat_sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		if (matches_cost_reduction_tags(p->get_cost_reduction_tags(), p_skill_tags)) {
			flat_sum += p->get_mp_cost_reduction_rate();
		}
	});
	return apply_rate_modifiers(base, STAT_TYPE_MP_COST_REDUCTION_RATE, 0.0, flat_sum, -1.0, 1.0);
}

double BattlerState::get_effective_tp_cost_reduction_rate_for_tags(const godot::PackedStringArray &p_skill_tags) const {
	double base = 0.0;
	if (source_data.is_valid() && matches_cost_reduction_tags(source_data->get_cost_reduction_tags(), p_skill_tags)) {
		base = source_data->get_tp_cost_reduction_rate();
	}
	double flat_sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		if (matches_cost_reduction_tags(p->get_cost_reduction_tags(), p_skill_tags)) {
			flat_sum += p->get_tp_cost_reduction_rate();
		}
	});
	return std::clamp(base + flat_sum, -1.0, 1.0);
}

int32_t BattlerState::get_effective_mp_cost(int32_t p_base_mp_cost) const {
	return calculate_effective_mp_cost(p_base_mp_cost, 0.0, 0.0, 0, 0, godot::PackedStringArray());
}

int32_t BattlerState::calculate_effective_mp_cost(
		int32_t p_flat,
		double p_current_rate,
		double p_max_rate,
		int32_t p_min,
		int32_t p_max,
		const godot::PackedStringArray &p_skill_tags,
		bool p_ignore_cost_rate) const {
	const double raw = static_cast<double>(std::max(0, p_flat))
			+ static_cast<double>(current_mp) * std::max(0.0, p_current_rate)
			+ static_cast<double>(get_max_mp()) * std::max(0.0, p_max_rate);
	if (raw <= 0.0 && p_min <= 0) {
		return 0;
	}
	const double factor = p_ignore_cost_rate
			? 1.0
			: std::clamp(1.0 - get_effective_mp_cost_reduction_rate_for_tags(p_skill_tags), 0.0, 2.0);
	int32_t val = std::max(0, static_cast<int32_t>(std::lround(raw * factor)));
	if (p_min > 0) {
		val = std::max(val, p_min);
	}
	if (p_max > 0) {
		val = std::min(val, p_max);
	}
	return val;
}

double BattlerState::calculate_effective_tp_cost(
		double p_flat,
		double p_current_rate,
		double p_max_rate,
		double p_min,
		double p_max,
		const godot::PackedStringArray &p_skill_tags,
		bool p_ignore_cost_rate) const {
	const double raw = std::max(0.0, p_flat)
			+ current_tp * std::max(0.0, p_current_rate)
			+ static_cast<double>(get_max_tp()) * std::max(0.0, p_max_rate);
	if (raw <= 0.0 && p_min <= 0.0) {
		return 0.0;
	}
	const double factor = p_ignore_cost_rate
			? 1.0
			: std::clamp(1.0 - get_effective_tp_cost_reduction_rate_for_tags(p_skill_tags), 0.0, 2.0);
	double val = std::max(0.0, raw * factor);
	val = std::round(val * 10.0) / 10.0;
	if (p_min > 0.0) {
		val = std::max(val, p_min);
	}
	if (p_max > 0.0) {
		val = std::min(val, p_max);
	}
	return val;
}

int32_t BattlerState::calculate_effective_hp_cost(
		int32_t p_flat,
		double p_current_rate,
		double p_max_rate,
		int32_t p_min,
		int32_t p_max,
		const godot::PackedStringArray &p_skill_tags,
		bool p_ignore_cost_rate) const {
	const double raw = static_cast<double>(std::max(0, p_flat))
			+ static_cast<double>(current_hp) * std::max(0.0, p_current_rate)
			+ static_cast<double>(get_max_hp()) * std::max(0.0, p_max_rate);
	if (raw <= 0.0 && p_min <= 0) {
		return 0;
	}
	const double factor = p_ignore_cost_rate
			? 1.0
			: std::clamp(1.0 - get_effective_hp_cost_reduction_rate_for_tags(p_skill_tags), 0.0, 2.0);
	int32_t val = std::max(0, static_cast<int32_t>(std::lround(raw * factor)));
	if (p_min > 0) {
		val = std::max(val, p_min);
	}
	if (p_max > 0) {
		val = std::min(val, p_max);
	}
	return val;
}

int32_t BattlerState::calculate_effective_gold_cost(
		int32_t p_flat,
		double p_rate,
		int32_t p_min,
		int32_t p_max,
		int32_t p_current_gold) const {
	const double raw = static_cast<double>(std::max(0, p_flat))
			+ static_cast<double>(std::max(0, p_current_gold)) * std::max(0.0, p_rate);
	if (raw <= 0.0 && p_min <= 0) {
		return 0;
	}
	int32_t val = std::max(0, static_cast<int32_t>(std::lround(raw)));
	if (p_min > 0) {
		val = std::max(val, p_min);
	}
	if (p_max > 0) {
		val = std::min(val, p_max);
	}
	return val;
}

int32_t BattlerState::get_effective_skill_hp_cost(const godot::Ref<SkillData> &p_skill) const {
	if (!p_skill.is_valid()) {
		return 0;
	}
	return calculate_effective_hp_cost(
			p_skill->get_hp_cost(),
			p_skill->get_hp_cost_current_rate(),
			p_skill->get_hp_cost_max_rate(),
			p_skill->get_hp_cost_min(),
			p_skill->get_hp_cost_max(),
			p_skill->get_cost_reduction_tags(),
			p_skill->get_ignore_hp_cost_rate());
}

int32_t BattlerState::get_effective_skill_gold_cost(const godot::Ref<SkillData> &p_skill, int32_t p_current_gold) const {
	if (!p_skill.is_valid()) {
		return 0;
	}
	return calculate_effective_gold_cost(
			p_skill->get_gold_cost(),
			p_skill->get_gold_cost_rate(),
			p_skill->get_gold_cost_min(),
			p_skill->get_gold_cost_max(),
			p_current_gold);
}

int64_t BattlerState::calculate_effective_var_cost(
		int64_t p_flat,
		double p_rate,
		int64_t p_min,
		int64_t p_max,
		int64_t p_current_var) const {
	const double raw = static_cast<double>(std::max<int64_t>(0, p_flat))
			+ static_cast<double>(std::max<int64_t>(0, p_current_var)) * std::max(0.0, p_rate);
	if (raw <= 0.0 && p_min <= 0) {
		return 0;
	}
	int64_t val = std::max<int64_t>(0, static_cast<int64_t>(std::llround(raw)));
	if (p_min > 0) {
		val = std::max(val, p_min);
	}
	if (p_max > 0) {
		val = std::min(val, p_max);
	}
	return val;
}

int64_t BattlerState::get_effective_skill_var_cost(const godot::Ref<SkillData> &p_skill, int64_t p_current_var) const {
	if (!p_skill.is_valid() || p_skill->get_var_cost_key().is_empty()) {
		return 0;
	}
	return calculate_effective_var_cost(
			p_skill->get_var_cost(),
			p_skill->get_var_cost_rate(),
			p_skill->get_var_cost_min(),
			p_skill->get_var_cost_max(),
			p_current_var);
}

int32_t BattlerState::get_effective_skill_mp_cost(const godot::Ref<SkillData> &p_skill) const {
	if (!p_skill.is_valid()) {
		return 0;
	}
	return calculate_effective_mp_cost(
			p_skill->get_mp_cost(),
			p_skill->get_mp_cost_current_rate(),
			p_skill->get_mp_cost_max_rate(),
			p_skill->get_mp_cost_min(),
			p_skill->get_mp_cost_max(),
			p_skill->get_cost_reduction_tags(),
			p_skill->get_ignore_mp_cost_rate());
}

double BattlerState::get_effective_skill_tp_cost(const godot::Ref<SkillData> &p_skill) const {
	if (!p_skill.is_valid()) {
		return 0.0;
	}
	return calculate_effective_tp_cost(
			p_skill->get_tp_cost(),
			p_skill->get_tp_cost_current_rate(),
			p_skill->get_tp_cost_max_rate(),
			p_skill->get_tp_cost_min(),
			p_skill->get_tp_cost_max(),
			p_skill->get_cost_reduction_tags(),
			p_skill->get_ignore_tp_cost_rate());
}

double BattlerState::get_stat_value_by_type(int32_t p_stat_type) const {
	switch (p_stat_type) {
		case STAT_TYPE_ATTACK:
			return static_cast<double>(get_effective_attack());
		case STAT_TYPE_DEFENSE:
			return static_cast<double>(get_effective_defense());
		case STAT_TYPE_MAGIC_ATTACK:
			return static_cast<double>(get_effective_magic_attack());
		case STAT_TYPE_MAGIC_DEFENSE:
			return static_cast<double>(get_effective_magic_defense());
		case STAT_TYPE_AGILITY:
			return static_cast<double>(get_effective_agility());
		case STAT_TYPE_CUSTOM_1:
			return static_cast<double>(get_effective_custom_stat_1());
		case STAT_TYPE_CUSTOM_2:
			return static_cast<double>(get_effective_custom_stat_2());
		case STAT_TYPE_CUSTOM_3:
			return static_cast<double>(get_effective_custom_stat_3());
		case STAT_TYPE_CUSTOM_4:
			return static_cast<double>(get_effective_custom_stat_4());
		case STAT_TYPE_CUSTOM_5:
			return static_cast<double>(get_effective_custom_stat_5());
		default:
			return 0.0;
	}
}

double BattlerState::get_dependent_stat_value(int32_t p_dep_stat) const {
	switch (p_dep_stat) {
		case DEP_STAT_MAX_HP:
			return static_cast<double>(get_max_hp());
		case DEP_STAT_MAX_MP:
			return static_cast<double>(get_max_mp());
		case DEP_STAT_ATTACK:
			return static_cast<double>(get_effective_attack());
		case DEP_STAT_DEFENSE:
			return static_cast<double>(get_effective_defense());
		case DEP_STAT_MAGIC_ATTACK:
			return static_cast<double>(get_effective_magic_attack());
		case DEP_STAT_MAGIC_DEFENSE:
			return static_cast<double>(get_effective_magic_defense());
		case DEP_STAT_AGILITY:
			return static_cast<double>(get_effective_agility());
		case DEP_STAT_CUSTOM_1:
			return static_cast<double>(get_effective_custom_stat_1());
		case DEP_STAT_CUSTOM_2:
			return static_cast<double>(get_effective_custom_stat_2());
		case DEP_STAT_CUSTOM_3:
			return static_cast<double>(get_effective_custom_stat_3());
		case DEP_STAT_CUSTOM_4:
			return static_cast<double>(get_effective_custom_stat_4());
		case DEP_STAT_CUSTOM_5:
			return static_cast<double>(get_effective_custom_stat_5());
		default:
			return 0.0;
	}
}

double BattlerState::get_dependent_source_stat_base_value(int32_t p_dep_stat) const {
	const bool prev = is_evaluating_dependent_stats;
	is_evaluating_dependent_stats = true;
	const double val = get_dependent_stat_value(p_dep_stat);
	is_evaluating_dependent_stats = prev;
	return val;
}

double BattlerState::collect_dependent_and_snapshot_bonus_for_stat(int32_t p_target_dep_stat) const {
	if (is_evaluating_dependent_stats || p_target_dep_stat == DEP_STAT_NONE) {
		return 0.0;
	}
	const bool prev = is_evaluating_dependent_stats;
	is_evaluating_dependent_stats = true;
	double total = 0.0;

	// 1. ステータス変化（装備・パッシブ・状態異常）の能力値依存能力値増減
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const godot::TypedArray<StatDependentModifierEntry> entries = p->get_stat_dependent_modifiers();
		for (int64_t i = 0; i < entries.size(); ++i) {
			const godot::Ref<StatDependentModifierEntry> entry = entries[i];
			if (!entry.is_valid()) {
				continue;
			}
			if (entry->get_target_stat() == p_target_dep_stat &&
					entry->get_source_stat() != DEP_STAT_NONE &&
					entry->get_rate() != 0.0) {
				total += get_dependent_stat_value(entry->get_source_stat()) * entry->get_rate();
			}
		}
	});

	// 2. 付与中状態異常インスタンスに保存された状態効果量代入値（複数対応）
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns == 0) {
			continue;
		}
		for (const auto &snap : status.snapshots) {
			if (snap.target_stat == p_target_dep_stat && snap.value != 0.0) {
				total += snap.value;
			}
		}
	}

	is_evaluating_dependent_stats = prev;
	return total;
}

double BattlerState::evaluate_stat_references(const godot::TypedArray<StatReferenceEntry> &p_refs) const {
	double total = 0.0;
	for (int64_t i = 0; i < p_refs.size(); ++i) {
		const godot::Ref<StatReferenceEntry> entry = p_refs[i];
		if (entry.is_valid()) {
			total += get_stat_value_by_type(entry->get_stat_type()) * entry->get_multiplier();
		}
	}
	return total;
}

double BattlerState::get_effective_weapon_hp_drain_rate() const {
	return get_effective_weapon_hp_drain_rate_for_weapon(false, godot::Ref<EquipmentData>());
}

double BattlerState::get_effective_weapon_hp_drain_rate_for_weapon(
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon) const {
	double sum = 0.0;
	for_each_profile_for_weapon(p_filter_by_weapon, p_weapon, [&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_weapon_hp_drain_rate();
	});
	return std::max(0.0, sum);
}

double BattlerState::get_effective_weapon_mp_drain_rate() const {
	return get_effective_weapon_mp_drain_rate_for_weapon(false, godot::Ref<EquipmentData>());
}

double BattlerState::get_effective_weapon_mp_drain_rate_for_weapon(
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon) const {
	double sum = 0.0;
	for_each_profile_for_weapon(p_filter_by_weapon, p_weapon, [&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_weapon_mp_drain_rate();
	});
	return std::max(0.0, sum);
}

double BattlerState::get_effective_no_status_remove_on_attack_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_no_status_remove_on_attack_rate();
	});
	return std::clamp(sum, 0.0, 1.0);
}

double BattlerState::get_effective_auto_action_cancel_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_auto_action_cancel_rate();
	});
	return std::clamp(sum, 0.0, 1.0);
}

bool BattlerState::is_metal_body() const {
	return source_data.is_valid() && source_data->get_is_metal_body();
}

int32_t BattlerState::get_effective_metal_bonus_damage() const {
	int32_t sum = 0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_metal_bonus_damage();
	});
	return sum;
}

double BattlerState::get_effective_encounter_reduction_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_encounter_reduction_rate();
	});
	return std::clamp(sum, -5.0, 5.0);
}

double BattlerState::get_effective_full_heal_block_resistance() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_full_heal_block_resistance();
	});
	return std::clamp(sum, -10.0, 10.0);
}

double BattlerState::get_effective_shield_damage_resistance() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_shield_damage_resistance();
	});
	return std::clamp(sum, -10.0, 10.0);
}

double BattlerState::get_effective_surprise_reduction_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_surprise_reduction_rate();
	});
	return std::clamp(sum, -10.0, 10.0);
}

double BattlerState::get_effective_preemptive_bonus_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_preemptive_bonus_rate();
	});
	return std::clamp(sum, -10.0, 10.0);
}

bool BattlerState::has_disable_shield_reduction_status() const {
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid() && status.data->get_disable_shield_reduction()) {
			return true;
		}
	}
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		if (st.is_valid() && st->get_disable_shield_reduction()) {
			return true;
		}
	}
	return false;
}

godot::PackedStringArray BattlerState::get_auto_status_ids_from_passives_and_equipment() const {
	godot::PackedStringArray merged;
	auto collect = [&merged](const godot::Ref<StatModifierProfile> &p) {
		if (!p.is_valid()) {
			return;
		}
		const godot::PackedStringArray ids = p->get_auto_status_ids();
		for (int64_t i = 0; i < ids.size(); ++i) {
			if (!ids[i].is_empty() && !merged.has(ids[i])) {
				merged.push_back(ids[i]);
			}
		}
	};
	for (int64_t i = 0; i < resolved_skills.size(); ++i) {
		const godot::Ref<SkillData> sk = resolved_skills[i];
		if (sk.is_valid() && sk->get_action_type() == ACTION_TYPE_PASSIVE && is_passive_skill_active(sk)) {
			collect(sk->get_stat_changes());
		}
	}
	for (const auto &kv : get_ordered_equipped_entries()) {
		if (!kv.second.is_valid()) {
			continue;
		}
		if (weapon_filter_active && kv.second->get_equipment_category() == EQUIPMENT_CATEGORY_WEAPON) {
			continue;
		}
		collect(kv.second->get_stat_changes());
	}
	if (weapon_filter_active && active_weapon_filter.is_valid()) {
		collect(active_weapon_filter->get_stat_changes());
	}
	for (const auto &profile : equipment_profiles) {
		collect(profile);
	}
	return merged;
}

std::vector<godot::Ref<StatusEffectData>> BattlerState::get_active_auto_status_data_list() const {
	std::vector<godot::Ref<StatusEffectData>> list;
	if (!status_effect_db_ctx.is_valid() || is_evaluating_auto_status || !is_alive()) {
		return list;
	}
	is_evaluating_auto_status = true;
	const godot::PackedStringArray ids = get_auto_status_ids_from_passives_and_equipment();
	for (int64_t i = 0; i < ids.size(); ++i) {
		const godot::Ref<StatusEffectData> st = status_effect_db_ctx->get_status_effect_by_id(ids[i]);
		if (st.is_valid()) {
			list.push_back(st);
		}
	}
	is_evaluating_auto_status = false;
	return list;
}

int32_t BattlerState::get_max_ep() const {
	if (!source_data.is_valid()) {
		return 0;
	}
	return std::max(0, compute_leveled_value(source_data->get_base_ep(), source_data->get_ep_growth()));
}

int32_t BattlerState::get_used_ep() const {
	int32_t sum = 0;
	for (const auto &kv : equipped_items) {
		if (kv.second.is_valid()) {
			sum += kv.second->get_required_ep();
		}
	}
	return sum;
}

int32_t BattlerState::get_remaining_ep() const {
	return std::max(0, get_max_ep() - get_used_ep());
}

godot::PackedStringArray BattlerState::get_unlocked_weapon_slot_ids(const godot::String &p_exclude_slot_id) const {
	godot::PackedStringArray unlocked;
	auto push_unique = [&unlocked](const godot::PackedStringArray &p_ids) {
		for (int64_t i = 0; i < p_ids.size(); ++i) {
			if (!p_ids[i].is_empty() && !unlocked.has(p_ids[i])) {
				unlocked.push_back(p_ids[i]);
			}
		}
	};
	// 1. 味方本体が持つ武器欄装備可能スロット解放
	if (source_data.is_valid() && is_ally_character()) {
		push_unique(source_data->get_weapon_equipable_slot_ids());
	}
	// 2. 有効なパッシブスキル由来の武器欄装備可能スロット解放
	for (int64_t i = 0; i < resolved_skills.size(); ++i) {
		const godot::Ref<SkillData> sk = resolved_skills[i];
		if (sk.is_valid() && sk->get_action_type() == ACTION_TYPE_PASSIVE && is_passive_skill_active(sk)) {
			const godot::Ref<StatModifierProfile> prof = sk->get_stat_changes();
			if (prof.is_valid()) {
				push_unique(prof->get_weapon_equipable_slot_ids());
			}
		}
	}
	// 3. 装備品由来の武器欄装備可能スロット解放（換装先スロット自身は除外）
	const std::string exclude_key = p_exclude_slot_id.is_empty()
			? std::string()
			: std::string(p_exclude_slot_id.utf8().get_data());
	for (const auto &kv : equipped_items) {
		if ((!exclude_key.empty() && kv.first == exclude_key) || !kv.second.is_valid()) {
			continue;
		}
		const godot::Ref<StatModifierProfile> prof = kv.second->get_stat_changes();
		if (prof.is_valid()) {
			push_unique(prof->get_weapon_equipable_slot_ids());
		}
	}
	return unlocked;
}

bool BattlerState::can_equip(const godot::String &p_slot_id, const godot::Ref<EquipmentData> &p_equip) const {
	if (p_slot_id.is_empty() || !p_equip.is_valid()) {
		return false;
	}
	// 1. 装備可能箇所チェック（武器の場合は武器欄装備可能スロット解放も許可）
	const godot::PackedStringArray allowed = p_equip->get_equipable_slot_ids();
	bool slot_allowed = allowed.is_empty() || allowed.has(p_slot_id);
	if (!slot_allowed && p_equip->get_equipment_category() == EQUIPMENT_CATEGORY_WEAPON) {
		slot_allowed = get_unlocked_weapon_slot_ids(p_slot_id).has(p_slot_id);
	}
	if (!slot_allowed) {
		return false;
	}
	// 2. 同時装備禁止箇所チェック（既存装備の禁止スロット or 新装備の禁止スロットとの衝突）
	const std::string target_key(p_slot_id.utf8().get_data());
	const godot::PackedStringArray new_blocked = p_equip->get_blocked_slot_ids();
	int32_t ep_without_target = 0;
	for (const auto &kv : equipped_items) {
		if (kv.first == target_key || !kv.second.is_valid()) {
			continue;
		}
		const godot::String other_slot(kv.first.c_str());
		if (new_blocked.has(other_slot)) {
			return false;
		}
		if (kv.second->get_blocked_slot_ids().has(p_slot_id)) {
			return false;
		}
		ep_without_target += kv.second->get_required_ep();
	}
	// 3. 必要EPチェック（EPが足りない装備は装備不可）
	if ((ep_without_target + p_equip->get_required_ep()) > get_max_ep()) {
		return false;
	}
	// 4. 装備条件チェック（汎用条件DB参照・空欄なら無条件で許可）
	return is_equip_condition_met(p_equip);
}

bool BattlerState::equip_item(const godot::String &p_slot_id, const godot::Ref<EquipmentData> &p_equip) {
	if (!can_equip(p_slot_id, p_equip)) {
		return false;
	}
	const std::string key(p_slot_id.utf8().get_data());
	if (equipped_items.find(key) == equipped_items.end()) {
		equipped_slot_order.push_back(key);
	}
	equipped_items[key] = p_equip;
	clamp_resources_to_max();
	return true;
}

void BattlerState::unequip_slot(const godot::String &p_slot_id) {
	const std::string key(p_slot_id.utf8().get_data());
	equipped_items.erase(key);
	equipped_slot_order.erase(
			std::remove(equipped_slot_order.begin(), equipped_slot_order.end(), key),
			equipped_slot_order.end());
	clamp_resources_to_max();
}

void BattlerState::clear_equipped_items() {
	equipped_items.clear();
	equipped_slot_order.clear();
	clamp_resources_to_max();
}

godot::Dictionary BattlerState::get_equipped_items() const {
	godot::Dictionary dict;
	for (const auto &kv : equipped_items) {
		if (kv.second.is_valid()) {
			dict[godot::String(kv.first.c_str())] = kv.second;
		}
	}
	return dict;
}

std::vector<godot::Ref<EquipmentData>> BattlerState::get_equipped_weapons() const {
	std::vector<godot::Ref<EquipmentData>> weapons;
	for (const auto &kv : get_ordered_equipped_entries()) {
		if (kv.second.is_valid() && kv.second->get_equipment_category() == EQUIPMENT_CATEGORY_WEAPON) {
			weapons.push_back(kv.second);
		}
	}
	return weapons;
}

int32_t BattlerState::get_equipped_weapon_count() const {
	return static_cast<int32_t>(get_equipped_weapons().size());
}

godot::PackedStringArray BattlerState::get_equipment_granted_skill_ids() const {
	godot::PackedStringArray merged;
	for (const auto &kv : get_ordered_equipped_entries()) {
		if (kv.second.is_valid()) {
			const godot::PackedStringArray ids = kv.second->get_granted_skill_ids();
			for (int64_t i = 0; i < ids.size(); ++i) {
				if (!ids[i].is_empty() && !merged.has(ids[i])) {
					merged.push_back(ids[i]);
				}
			}
		}
	}
	return merged;
}

int32_t BattlerState::get_effective_action_priority() const {
	int32_t total = 0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		total += p->get_action_priority();
	});
	return total;
}

int32_t BattlerState::get_extra_action_guaranteed_total() const {
	int32_t total = source_data.is_valid() ? source_data->get_extra_action_guaranteed() : 0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		total += p->get_extra_action_guaranteed();
	});
	return std::max(0, total);
}

std::vector<ExtraActionRollSpec> BattlerState::get_extra_action_roll_specs() const {
	std::vector<ExtraActionRollSpec> specs;
	if (source_data.is_valid() && source_data->get_extra_action_roll_count() > 0 && source_data->get_extra_action_chance() > 0.0) {
		specs.push_back({ source_data->get_extra_action_chance(), source_data->get_extra_action_roll_count() });
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		if (p->get_extra_action_roll_count() > 0 && p->get_extra_action_chance() > 0.0) {
			specs.push_back({ p->get_extra_action_chance(), p->get_extra_action_roll_count() });
		}
	});
	return specs;
}

int32_t BattlerState::get_extra_skill_activations(int32_t p_skill_type) const {
	int32_t sum = 0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		if (p_skill_type == 1) {
			sum += p->get_skill_type_1_extra_activations();
		} else if (p_skill_type == 2) {
			sum += p->get_skill_type_2_extra_activations();
		} else if (p_skill_type == 3) {
			sum += p->get_skill_type_3_extra_activations();
		}
	});
	return sum;
}

double BattlerState::get_effective_physical_damage_reduction_rate() const {
	// 減少率（0 < r < 1）は残存率乗算、増加（r < 0）は加算合算し、100%未満の重ね掛けによる無敵化を防ぐ
	double weakness_add = 0.0;
	double mitigation_mul = 1.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double r = p->get_physical_damage_reduction_rate();
		if (r >= 1.0) {
			mitigation_mul = 0.0;
		} else if (r > 0.0) {
			mitigation_mul *= (1.0 - r);
		} else if (r < 0.0) {
			weakness_add += (-r);
		}
	});
	const double damage_mult = (1.0 + weakness_add) * mitigation_mul;
	return std::clamp(1.0 - damage_mult, -2.0, 1.0);
}

double BattlerState::get_effective_magic_damage_reduction_rate() const {
	double weakness_add = 0.0;
	double mitigation_mul = 1.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double r = p->get_magic_damage_reduction_rate();
		if (r >= 1.0) {
			mitigation_mul = 0.0;
		} else if (r > 0.0) {
			mitigation_mul *= (1.0 - r);
		} else if (r < 0.0) {
			weakness_add += (-r);
		}
	});
	const double damage_mult = (1.0 + weakness_add) * mitigation_mul;
	return std::clamp(1.0 - damage_mult, -2.0, 1.0);
}

double BattlerState::get_effective_critical_nullify_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_critical_nullify_rate();
	});
	return std::clamp(sum, 0.0, 1.0);
}

int32_t BattlerState::get_effective_inflict_status_turn_bonus() const {
	int32_t sum = 0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_inflict_status_turn_bonus();
	});
	return sum;
}

int32_t BattlerState::get_effective_receive_status_turn_reduction() const {
	int32_t sum = 0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_receive_status_turn_reduction();
	});
	return sum;
}

double BattlerState::get_effective_physical_damage_reflect_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_physical_damage_reflect_rate();
	});
	return std::max(0.0, sum);
}

double BattlerState::get_effective_magic_damage_reflect_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_magic_damage_reflect_rate();
	});
	return std::max(0.0, sum);
}

bool BattlerState::get_ignore_weapon_evasion() const {
	return get_ignore_weapon_evasion_for_weapon(false, godot::Ref<EquipmentData>());
}

bool BattlerState::get_ignore_weapon_evasion_for_weapon(
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon) const {
	bool ignored = false;
	for_each_profile_for_weapon(p_filter_by_weapon, p_weapon, [&](const godot::Ref<StatModifierProfile> &p) {
		if (p->get_ignore_weapon_evasion()) {
			ignored = true;
		}
	});
	return ignored;
}

bool BattlerState::get_ignore_weapon_guard() const {
	return get_ignore_weapon_guard_for_weapon(false, godot::Ref<EquipmentData>());
}

bool BattlerState::get_ignore_weapon_guard_for_weapon(
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon) const {
	bool ignored = false;
	for_each_profile_for_weapon(p_filter_by_weapon, p_weapon, [&](const godot::Ref<StatModifierProfile> &p) {
		if (p->get_ignore_weapon_guard()) {
			ignored = true;
		}
	});
	return ignored;
}

double BattlerState::get_effective_physical_skill_reflect_rate() const {
	double sum = source_data.is_valid() ? source_data->get_physical_skill_reflect_rate() : 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_physical_skill_reflect_rate();
	});
	return std::clamp(sum, 0.0, 1.0);
}

double BattlerState::get_effective_magic_skill_reflect_rate() const {
	double sum = source_data.is_valid() ? source_data->get_magic_skill_reflect_rate() : 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_magic_skill_reflect_rate();
	});
	return std::clamp(sum, 0.0, 1.0);
}

ElementResistanceResult BattlerState::compute_element_resistance_result(
		const godot::String &p_element_id,
		bool p_absorb_priority) const {
	auto append_int_resistance = [&](std::vector<int32_t> &r_out, const godot::Dictionary &p_dict) {
		if (!p_dict.has(p_element_id)) {
			return;
		}
		const double rate = static_cast<double>(p_dict[p_element_id]);
		const int32_t val = static_cast<int32_t>(std::lround(rate * 100.0));
		if (val != 0) {
			r_out.push_back(val);
		}
	};

	// Stage 1: 本体 + 装備 + 有効パッシブの耐性要素リストを収集
	std::vector<int32_t> stage1_values;
	if (source_data.is_valid()) {
		append_int_resistance(stage1_values, source_data->get_element_resistances());
	}
	for (const auto &kv : get_ordered_equipped_entries()) {
		if (kv.second.is_valid()) {
			const godot::Ref<StatModifierProfile> p = kv.second->get_stat_changes();
			if (p.is_valid()) {
				append_int_resistance(stage1_values, p->get_element_resistances());
			}
		}
	}
	for (const auto &p : equipment_profiles) {
		if (p.is_valid()) {
			append_int_resistance(stage1_values, p->get_element_resistances());
		}
	}
	for (int64_t i = 0; i < resolved_skills.size(); ++i) {
		const godot::Ref<SkillData> skill = resolved_skills[i];
		if (skill.is_valid() && skill->get_action_type() == ACTION_TYPE_PASSIVE && is_passive_skill_active(skill)) {
			const godot::Ref<StatModifierProfile> p = skill->get_stat_changes();
			if (p.is_valid()) {
				append_int_resistance(stage1_values, p->get_element_resistances());
			}
		}
	}

	// Stage 2: 状態異常（通常 + 動的自動付与状態）の耐性要素リストを収集
	std::vector<int32_t> stage2_values;
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid()) {
			const godot::Ref<StatModifierProfile> p = status.data->get_stat_changes();
			if (p.is_valid()) {
				append_int_resistance(stage2_values, p->get_element_resistances());
			}
		}
	}
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		if (!st.is_valid()) {
			continue;
		}
		bool dup = false;
		for (const auto &as : active_status_effects) {
			if (as.remaining_turns != 0 && as.data.is_valid() && as.data->get_status_id() == st->get_status_id()) {
				dup = true;
				break;
			}
		}
		if (dup) {
			continue;
		}
		const godot::Ref<StatModifierProfile> p = st->get_stat_changes();
		if (p.is_valid()) {
			append_int_resistance(stage2_values, p->get_element_resistances());
		}
	}

	const bool ally = is_ally_character();
	std::vector<int32_t> combined_values;
	if (element_db_ctx.is_valid()) {
		const ElementResistanceResult s1_res = StatResistanceCalculator::calculate_element_resistance_phases(
				stage1_values, p_absorb_priority);
		const double clamped_s1 = element_db_ctx->clamp_equip_passive_resistance(s1_res.effective_resistance, ally);
		if (std::abs(clamped_s1 - s1_res.effective_resistance) > 1e-6) {
			const int32_t capped_int = static_cast<int32_t>(std::lround(clamped_s1 * 100.0));
			if (capped_int != 0) {
				combined_values.push_back(capped_int);
			}
		} else {
			combined_values.insert(combined_values.end(), stage1_values.begin(), stage1_values.end());
		}
	} else {
		combined_values.insert(combined_values.end(), stage1_values.begin(), stage1_values.end());
	}
	combined_values.insert(combined_values.end(), stage2_values.begin(), stage2_values.end());

	ElementResistanceResult final_res = StatResistanceCalculator::calculate_element_resistance_phases(
			combined_values, p_absorb_priority);

	if (element_db_ctx.is_valid()) {
		const double clamped_final = element_db_ctx->clamp_final_resistance(final_res.effective_resistance, ally);
		if (std::abs(clamped_final - final_res.effective_resistance) > 1e-6) {
			final_res.effective_resistance = clamped_final;
			final_res.damage_multiplier = 1.0 - clamped_final;
			final_res.is_absorbed = (final_res.damage_multiplier < 0.0);
			final_res.is_nullified = (final_res.damage_multiplier == 0.0);
		}
	}
	return final_res;
}

double BattlerState::get_element_resistance(const godot::String &p_element_id) const {
	const bool absorb_prio = element_db_ctx.is_valid() ? element_db_ctx->get_absorb_priority() : false;
	return compute_element_resistance_result(p_element_id, absorb_prio).effective_resistance;
}

double BattlerState::get_element_resistance_ex(const godot::String &p_element_id, bool p_absorb_priority) const {
	return compute_element_resistance_result(p_element_id, p_absorb_priority).effective_resistance;
}

double BattlerState::get_element_damage_multiplier(const godot::String &p_element_id) const {
	const bool absorb_prio = element_db_ctx.is_valid() ? element_db_ctx->get_absorb_priority() : false;
	return compute_element_resistance_result(p_element_id, absorb_prio).damage_multiplier;
}

double BattlerState::get_element_damage_multiplier_ex(const godot::String &p_element_id, bool p_absorb_priority) const {
	return compute_element_resistance_result(p_element_id, p_absorb_priority).damage_multiplier;
}

double BattlerState::get_element_power_bonus(const godot::String &p_element_id) const {
	double sum = 0.0;
	if (source_data.is_valid()) {
		sum += read_dictionary_rate(source_data->get_element_power_bonuses(), p_element_id);
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += read_dictionary_rate(p->get_element_power_bonuses(), p_element_id);
	});
	return sum;
}

double BattlerState::get_status_resistance(const godot::String &p_status_id) const {
	double sum = 0.0;
	if (source_data.is_valid()) {
		sum += read_dictionary_rate(source_data->get_status_resistances(), p_status_id);
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += read_dictionary_rate(p->get_status_resistances(), p_status_id);
	});
	// 負の値は状態弱点（例: -0.5 で付与率1.5倍）、正の値は耐性（1.0 で完全無効）
	return std::clamp(sum, -2.0, 1.0);
}

double BattlerState::get_effective_element_weakness_reduction_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_element_weakness_reduction_rate();
	});
	return std::clamp(sum, -5.0, 1.0);
}

godot::PackedStringArray BattlerState::get_effective_skill_tags() const {
	godot::PackedStringArray merged;
	auto append_unique = [&merged](const godot::PackedStringArray &p_tags) {
		for (int64_t i = 0; i < p_tags.size(); ++i) {
			const godot::String tag = p_tags[i];
			if (!tag.is_empty() && !merged.has(tag)) {
				merged.push_back(tag);
			}
		}
	};

	if (source_data.is_valid()) {
		append_unique(source_data->get_skill_tags());
	}
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		append_unique(p->get_skill_tags());
	});
	return merged;
}

bool BattlerState::has_skill_tag(const godot::String &p_tag) const {
	return get_effective_skill_tags().has(p_tag);
}

godot::PackedStringArray BattlerState::get_equipment_tags() const {
	if (source_data.is_valid()) {
		return source_data->get_equipment_tags();
	}
	return godot::PackedStringArray();
}

bool BattlerState::has_equipment_tag(const godot::String &p_tag) const {
	return get_equipment_tags().has(p_tag);
}

godot::PackedStringArray BattlerState::get_attack_element_ids() const {
	if (source_data.is_valid()) {
		return source_data->get_attack_element_ids();
	}
	return godot::PackedStringArray();
}

godot::TypedArray<StatusInflictEntry> BattlerState::get_attack_status_inflicts() const {
	if (source_data.is_valid()) {
		return source_data->get_attack_status_inflicts();
	}
	return godot::TypedArray<StatusInflictEntry>();
}

int32_t BattlerState::get_effective_reward_exp() const {
	if (escaped_from_battle || !source_data.is_valid()) {
		return 0;
	}
	const int32_t base_exp = source_data->calculate_reward_exp(current_level);
	return std::max(0, static_cast<int32_t>(std::lround(static_cast<double>(base_exp) * exp_reward_multiplier)));
}

int32_t BattlerState::get_effective_reward_gold() const {
	if (escaped_from_battle || !source_data.is_valid()) {
		return 0;
	}
	const int32_t base_gold = source_data->calculate_reward_gold(current_level);
	return std::max(0, static_cast<int32_t>(std::lround(static_cast<double>(base_gold) * gold_reward_multiplier)));
}

double BattlerState::get_effective_exp_gain_bonus_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_exp_gain_bonus_rate();
	});
	return std::clamp(sum, -0.9, 10.0);
}

double BattlerState::get_effective_gold_gain_bonus_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_gold_gain_bonus_rate();
	});
	return std::clamp(sum, -0.9, 10.0);
}

int32_t BattlerState::get_effective_steal_bonus_count() const {
	int32_t sum = 0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_steal_bonus_count();
	});
	return std::max(0, sum);
}

double BattlerState::get_effective_steal_bonus_rate() const {
	double sum = 0.0;
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		sum += p->get_steal_bonus_rate();
	});
	return std::clamp(sum, -1.0, 10.0);
}

void BattlerState::add_equipment_profile(const godot::Ref<StatModifierProfile> &p_profile) {
	if (p_profile.is_valid()) {
		equipment_profiles.push_back(p_profile);
		clamp_resources_to_max();
	}
}

void BattlerState::clear_equipment_profiles() {
	equipment_profiles.clear();
	clamp_resources_to_max();
}

void BattlerState::add_or_refresh_status_effect(
		const godot::Ref<StatusEffectData> &p_status,
		int32_t p_turns,
		bool p_just_applied) {
	add_or_refresh_status_effect_ex(p_status, p_turns, p_just_applied, DEP_STAT_NONE, 0.0);
}

int32_t BattlerState::add_permanent_stat_bonus(int32_t p_dep_stat, int32_t p_delta) {
	if (p_dep_stat < DEP_STAT_MAX_HP || p_dep_stat > DEP_STAT_CUSTOM_5 || p_delta == 0) {
		return 0;
	}
	const int64_t next_val = std::clamp<int64_t>(
			static_cast<int64_t>(permanent_stat_bonuses[p_dep_stat]) + static_cast<int64_t>(p_delta),
			-999999999LL,
			999999999LL);
	const int32_t actual_delta = static_cast<int32_t>(next_val) - permanent_stat_bonuses[p_dep_stat];
	if (next_val == 0) {
		permanent_stat_bonuses.erase(p_dep_stat);
	} else {
		permanent_stat_bonuses[p_dep_stat] = static_cast<int32_t>(next_val);
	}
	clamp_resources_to_max(true);
	return actual_delta;
}

int32_t BattlerState::get_permanent_stat_bonus(int32_t p_dep_stat) const {
	if (p_dep_stat < DEP_STAT_MAX_HP || p_dep_stat > DEP_STAT_CUSTOM_5) {
		return 0;
	}
	const auto it = permanent_stat_bonuses.find(p_dep_stat);
	return (it != permanent_stat_bonuses.end()) ? it->second : 0;
}

godot::Dictionary BattlerState::get_permanent_stat_bonuses_for_save() const {
	godot::Dictionary dict;
	for (const auto &kv : permanent_stat_bonuses) {
		if (kv.second != 0) {
			dict[godot::String::num_int64(kv.first)] = kv.second;
		}
	}
	return dict;
}

void BattlerState::restore_permanent_stat_bonuses(const godot::Dictionary &p_dict) {
	permanent_stat_bonuses.clear();
	const godot::Array keys = p_dict.keys();
	for (int64_t i = 0; i < keys.size(); ++i) {
		const int32_t stat_key = static_cast<int32_t>(godot::String(keys[i]).to_int());
		const int32_t val = static_cast<int32_t>(p_dict[keys[i]]);
		if (stat_key >= DEP_STAT_MAX_HP && stat_key <= DEP_STAT_CUSTOM_5 && val != 0) {
			permanent_stat_bonuses[stat_key] = val;
		}
	}
	clamp_resources_to_max(true);
}

godot::String BattlerState::get_dependent_stat_display_name(int32_t p_dep_stat) {
	switch (p_dep_stat) {
		case DEP_STAT_MAX_HP: return godot::String::utf8("最大HP");
		case DEP_STAT_MAX_MP: return godot::String::utf8("最大MP");
		case DEP_STAT_ATTACK: return godot::String::utf8("攻撃力");
		case DEP_STAT_DEFENSE: return godot::String::utf8("防御力");
		case DEP_STAT_MAGIC_ATTACK: return godot::String::utf8("魔法力");
		case DEP_STAT_MAGIC_DEFENSE: return godot::String::utf8("抵抗力");
		case DEP_STAT_AGILITY: return godot::String::utf8("敏捷性");
		case DEP_STAT_CUSTOM_1: return godot::String::utf8("カスタム1");
		case DEP_STAT_CUSTOM_2: return godot::String::utf8("カスタム2");
		case DEP_STAT_CUSTOM_3: return godot::String::utf8("カスタム3");
		case DEP_STAT_CUSTOM_4: return godot::String::utf8("カスタム4");
		case DEP_STAT_CUSTOM_5: return godot::String::utf8("カスタム5");
		default: return godot::String();
	}
}

void BattlerState::add_or_refresh_status_effect_ex(
		const godot::Ref<StatusEffectData> &p_status,
		int32_t p_turns,
		bool p_just_applied,
		int32_t p_snapshot_target_stat,
		double p_snapshot_value) {
	std::vector<StatusEffectSnapshot> snaps;
	if (p_snapshot_target_stat != DEP_STAT_NONE && p_snapshot_value != 0.0) {
		StatusEffectSnapshot s;
		s.target_stat = p_snapshot_target_stat;
		s.value = p_snapshot_value;
		s.rate = p_status.is_valid() ? p_status->get_effect_value_source_rate() : 0.0;
		snaps.push_back(s);
	}
	add_or_refresh_status_effect_snapshots(p_status, p_turns, p_just_applied, snaps);
}

void BattlerState::add_or_refresh_status_effect_snapshots_array(
		const godot::Ref<StatusEffectData> &p_status,
		int32_t p_turns,
		bool p_just_applied,
		const godot::Array &p_snapshots) {
	std::vector<StatusEffectSnapshot> snaps;
	for (int64_t i = 0; i < p_snapshots.size(); ++i) {
		if (p_snapshots[i].get_type() != godot::Variant::DICTIONARY) {
			continue;
		}
		const godot::Dictionary d = p_snapshots[i];
		const int32_t target_stat = d.has("target_stat") ? static_cast<int32_t>(d["target_stat"]) : static_cast<int32_t>(DEP_STAT_NONE);
		const double value = d.has("value") ? static_cast<double>(d["value"]) : 0.0;
		const double rate = d.has("rate") ? static_cast<double>(d["rate"]) : 0.0;
		if (target_stat != DEP_STAT_NONE && value != 0.0) {
			StatusEffectSnapshot s;
			s.target_stat = target_stat;
			s.value = value;
			s.rate = rate;
			snaps.push_back(s);
		}
	}
	add_or_refresh_status_effect_snapshots(p_status, p_turns, p_just_applied, snaps);
}

void BattlerState::add_or_refresh_status_effect_snapshots(
		const godot::Ref<StatusEffectData> &p_status,
		int32_t p_turns,
		bool p_just_applied,
		const std::vector<StatusEffectSnapshot> &p_snapshots) {
	// p_turns == -1 は永久持続を表す
	if (!is_alive() || !p_status.is_valid() || p_turns == 0) {
		return;
	}

	const godot::String id = p_status->get_status_id();
	for (auto &existing : active_status_effects) {
		if (existing.data.is_valid() && existing.data->get_status_id() == id) {
			existing.data = p_status;
			if (p_status->get_duration_calc_mode() == STATUS_DURATION_ADD &&
					existing.remaining_turns > 0 &&
					p_turns > 0) {
				const int32_t max_cap = p_status->get_effective_duration_add_max();
				existing.remaining_turns = std::min(max_cap, existing.remaining_turns + p_turns);
			} else {
				existing.remaining_turns = p_turns;
			}
			existing.just_applied = p_just_applied;
			// 重複付与時はエントリごとに重複前と重複後の発動者能力値が高い方（負割合時はより低い値）を採用
			if (!p_snapshots.empty()) {
				if (existing.snapshots.empty()) {
					existing.snapshots = p_snapshots;
				} else {
					for (size_t i = 0; i < p_snapshots.size(); ++i) {
						const auto &ns = p_snapshots[i];
						if (ns.target_stat == DEP_STAT_NONE) {
							continue;
						}
						if (i < existing.snapshots.size() && existing.snapshots[i].target_stat == ns.target_stat) {
							const bool new_is_higher_source = (ns.rate < 0.0)
									? (ns.value < existing.snapshots[i].value)
									: (ns.value > existing.snapshots[i].value);
							if (new_is_higher_source) {
								existing.snapshots[i] = ns;
							}
						} else if (i >= existing.snapshots.size()) {
							existing.snapshots.push_back(ns);
						} else {
							existing.snapshots[i] = ns;
						}
					}
				}
			}
			clamp_resources_to_max();
			return;
		}
	}

	ActiveStatusEffect entry;
	entry.data = p_status;
	entry.remaining_turns = p_turns;
	entry.just_applied = p_just_applied;
	entry.snapshots = p_snapshots;
	active_status_effects.push_back(entry);
	clamp_resources_to_max();
}

bool BattlerState::has_status_effect(const godot::String &p_status_id) const {
	if (p_status_id.is_empty()) {
		return false;
	}
	for (const auto &entry : active_status_effects) {
		if (entry.remaining_turns != 0 && entry.data.is_valid() && entry.data->get_status_id() == p_status_id) {
			return true;
		}
	}
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		if (st.is_valid() && st->get_status_id() == p_status_id) {
			return true;
		}
	}
	for (const auto &mod : active_modifiers) {
		if (mod.remaining_turns > 0 && mod.modifier_id == p_status_id) {
			return true;
		}
	}
	return false;
}

bool BattlerState::remove_status_effect(const godot::String &p_status_id) {
	godot::String dummy;
	return remove_status_effect_with_name(p_status_id, dummy);
}

bool BattlerState::remove_status_effect_with_name(const godot::String &p_status_id, godot::String &r_removed_name) {
	godot::Ref<StatusEffectData> dummy_data;
	return remove_status_effect_with_data(p_status_id, dummy_data, r_removed_name);
}

bool BattlerState::remove_status_effect_with_data(
		const godot::String &p_status_id,
		godot::Ref<StatusEffectData> &r_removed_data,
		godot::String &r_removed_name) {
	bool removed = false;
	r_removed_data.unref();
	for (auto it = active_status_effects.begin(); it != active_status_effects.end();) {
		if (it->data.is_valid() && it->data->get_status_id() == p_status_id) {
			r_removed_data = it->data;
			r_removed_name = it->data->get_display_name();
			it = active_status_effects.erase(it);
			removed = true;
		} else {
			++it;
		}
	}
	for (auto it = active_modifiers.begin(); it != active_modifiers.end();) {
		if (it->modifier_id == p_status_id) {
			if (r_removed_name.is_empty()) {
				r_removed_name = it->display_name.is_empty() ? it->modifier_id : it->display_name;
			}
			it = active_modifiers.erase(it);
			removed = true;
		} else {
			++it;
		}
	}
	if (removed) {
		clamp_resources_to_max();
	}
	return removed;
}

godot::PackedStringArray BattlerState::get_profile_attack_element_ids() const {
	return get_profile_attack_element_ids_for_weapon(false, godot::Ref<EquipmentData>());
}

godot::PackedStringArray BattlerState::get_profile_attack_element_ids_for_weapon(
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon) const {
	godot::PackedStringArray merged;
	for_each_profile_for_weapon(p_filter_by_weapon, p_weapon, [&merged](const godot::Ref<StatModifierProfile> &p) {
		const godot::PackedStringArray elems = p->get_attack_element_ids();
		for (int64_t i = 0; i < elems.size(); ++i) {
			if (!elems[i].is_empty() && !merged.has(elems[i])) {
				merged.push_back(elems[i]);
			}
		}
	});
	return merged;
}

godot::TypedArray<StatusInflictEntry> BattlerState::get_profile_attack_status_inflicts() const {
	return get_profile_attack_status_inflicts_for_weapon(false, godot::Ref<EquipmentData>());
}

godot::TypedArray<StatusInflictEntry> BattlerState::get_profile_attack_status_inflicts_for_weapon(
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon) const {
	godot::TypedArray<StatusInflictEntry> merged;
	for_each_profile_for_weapon(p_filter_by_weapon, p_weapon, [&merged](const godot::Ref<StatModifierProfile> &p) {
		const godot::TypedArray<StatusInflictEntry> list = p->get_attack_status_inflicts();
		for (int64_t i = 0; i < list.size(); ++i) {
			merged.push_back(list[i]);
		}
	});
	return merged;
}

bool BattlerState::is_invincible() const {
	bool inv = false;
	for_each_profile([&inv](const godot::Ref<StatModifierProfile> &p) {
		if (p->get_is_invincible()) {
			inv = true;
		}
	});
	return inv;
}

bool BattlerState::is_in_wipe_state() const {
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid()) {
			if (status.data->get_instant_death_mode() == INSTANT_DEATH_WIPE_STATE) {
				return true;
			}
		}
	}
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		if (st.is_valid() && st->get_instant_death_mode() == INSTANT_DEATH_WIPE_STATE) {
			return true;
		}
	}
	return false;
}

bool BattlerState::is_defeated_or_wiped() const {
	return !is_alive() || is_in_wipe_state();
}

bool BattlerState::is_effective_guarding() const {
	if (is_guarding) {
		return true;
	}
	bool guard = false;
	for_each_profile([&guard](const godot::Ref<StatModifierProfile> &p) {
		if (p->get_is_guard_state()) {
			guard = true;
		}
	});
	return guard;
}

double BattlerState::get_effective_guard_damage_multiplier() const {
	double max_reduction = is_guarding ? 0.5 : 0.0;
	for_each_profile([&max_reduction](const godot::Ref<StatModifierProfile> &p) {
		if (p->get_is_guard_state()) {
			max_reduction = std::max(max_reduction, p->get_guard_damage_reduction_rate());
		}
	});
	return std::clamp(1.0 - max_reduction, 0.0, 1.0);
}

int32_t BattlerState::get_effective_evasion_coefficient(int32_t p_damage_type) const {
	int32_t coeff = 0;
	for_each_profile([&coeff, p_damage_type](const godot::Ref<StatModifierProfile> &p) {
		bool applies = false;
		if (p_damage_type == DAMAGE_TYPE_PHYSICAL) {
			applies = p->get_evasion_coeff_physical();
		} else if (p_damage_type == DAMAGE_TYPE_MAGIC) {
			applies = p->get_evasion_coeff_magic();
		} else {
			applies = p->get_evasion_coeff_other();
		}
		if (applies) {
			coeff += p->get_evasion_coefficient();
		}
	});
	return coeff;
}

void BattlerState::get_effective_action_restriction(int32_t &r_mode, double &r_chance) const {
	r_mode = ACTION_RESTRICTION_NONE;
	r_chance = 0.0;
	auto check_status = [&](const godot::Ref<StatusEffectData> &p_st) {
		if (!p_st.is_valid()) {
			return;
		}
		const int32_t mode = p_st->get_action_restriction();
		if (mode > ACTION_RESTRICTION_NONE) {
			// 行動制限は優先度順 (行動不能 > 自分攻撃 > 味方攻撃 > 敵味方攻撃 > 敵攻撃) で上書き
			if (mode > r_mode) {
				r_mode = mode;
			}
			// 確率は高い方で上書き
			r_chance = std::max(r_chance, p_st->get_action_restriction_chance());
		}
	};
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0) {
			check_status(status.data);
		}
	}
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		check_status(st);
	}
}

std::vector<godot::Ref<StatusEffectData>> BattlerState::get_active_status_data_list() const {
	std::vector<godot::Ref<StatusEffectData>> list;
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid()) {
			list.push_back(status.data);
		}
	}
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		if (!st.is_valid()) {
			continue;
		}
		bool dup = false;
		for (const auto &existing : list) {
			if (existing.is_valid() && existing->get_status_id() == st->get_status_id()) {
				dup = true;
				break;
			}
		}
		if (!dup) {
			list.push_back(st);
		}
	}
	return list;
}

std::vector<godot::Ref<StatusEffectData>> BattlerState::get_removable_status_data_list() const {
	// 自動付与状態はスキル解除や自動解除フラグの対象外のため、active_status_effects のみ返す
	std::vector<godot::Ref<StatusEffectData>> list;
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid()) {
			list.push_back(status.data);
		}
	}
	return list;
}

std::vector<godot::Ref<JammerEntry>> BattlerState::collect_active_jammers() const {
	// 評価順: 1. バトラー（共通） → 2. パッシブスキル → 3. 状態異常（それぞれ配列順・登録順で決定論的）
	std::vector<godot::Ref<JammerEntry>> list;
	auto append_array = [&list](const godot::TypedArray<JammerEntry> &p_entries) {
		for (int64_t i = 0; i < p_entries.size(); ++i) {
			const godot::Ref<JammerEntry> entry = p_entries[i];
			if (entry.is_valid() && !entry->get_skill_id().is_empty()) {
				list.push_back(entry);
			}
		}
	};

	if (source_data.is_valid()) {
		append_array(source_data->get_jammers());
	}

	for (int64_t i = 0; i < resolved_skills.size(); ++i) {
		const godot::Ref<SkillData> skill = resolved_skills[i];
		if (skill.is_valid() && skill->get_action_type() == ACTION_TYPE_PASSIVE && is_passive_skill_active(skill)) {
			append_array(skill->get_jammers());
		}
	}

	const std::vector<godot::Ref<StatusEffectData>> active_statuses = get_active_status_data_list();
	for (const auto &st : active_statuses) {
		if (st.is_valid()) {
			append_array(st->get_jammers());
		}
	}

	return list;
}

godot::String BattlerState::format_status_message(
		const godot::String &p_template,
		const godot::String &p_status_name) const {
	if (p_template.is_empty()) {
		return godot::String();
	}
	return p_template.replace("%1", get_display_name()).replace("%2", p_status_name);
}

void BattlerState::apply_cooldown(const godot::String &p_skill_id, const godot::String &p_cooldown_tag, int32_t p_turns, bool p_just_set) {
	if (p_turns <= 0) {
		return;
	}
	if (!p_cooldown_tag.is_empty()) {
		const std::string tag_key(p_cooldown_tag.utf8().get_data());
		auto &entry = tag_cooldowns[tag_key];
		entry.remaining = std::max(entry.remaining, p_turns);
		entry.just_set = p_just_set;
	} else if (!p_skill_id.is_empty()) {
		const std::string skill_key(p_skill_id.utf8().get_data());
		auto &entry = skill_cooldowns[skill_key];
		entry.remaining = std::max(entry.remaining, p_turns);
		entry.just_set = p_just_set;
	}
}

int32_t BattlerState::get_action_remaining_cooldown(const godot::String &p_skill_id, const godot::String &p_cooldown_tag) const {
	int32_t max_cd = 0;
	if (!p_cooldown_tag.is_empty()) {
		const auto it = tag_cooldowns.find(std::string(p_cooldown_tag.utf8().get_data()));
		if (it != tag_cooldowns.end()) {
			max_cd = std::max(max_cd, it->second.remaining);
		}
	}
	if (!p_skill_id.is_empty()) {
		const auto it = skill_cooldowns.find(std::string(p_skill_id.utf8().get_data()));
		if (it != skill_cooldowns.end()) {
			max_cd = std::max(max_cd, it->second.remaining);
		}
	}
	return max_cd;
}

int32_t BattlerState::get_skill_remaining_cooldown(const godot::Ref<SkillData> &p_skill) const {
	if (!p_skill.is_valid()) {
		return 0;
	}
	return get_action_remaining_cooldown(p_skill->get_skill_id(), p_skill->get_cooldown_tag());
}

void BattlerState::apply_battle_cooldown(const godot::String &p_skill_id, const godot::String &p_cooldown_tag, int32_t p_battles) {
	const int32_t clamped = std::clamp(p_battles, 0, 9);
	if (clamped <= 0) {
		return;
	}
	if (!p_cooldown_tag.is_empty()) {
		const std::string tag_key(p_cooldown_tag.utf8().get_data());
		tag_battle_cooldowns[tag_key] = std::max(tag_battle_cooldowns[tag_key], clamped);
	} else if (!p_skill_id.is_empty()) {
		const std::string skill_key(p_skill_id.utf8().get_data());
		skill_battle_cooldowns[skill_key] = std::max(skill_battle_cooldowns[skill_key], clamped);
	}
}

int32_t BattlerState::get_action_remaining_battle_cooldown(const godot::String &p_skill_id, const godot::String &p_cooldown_tag) const {
	int32_t max_cd = 0;
	if (!p_cooldown_tag.is_empty()) {
		const auto it = tag_battle_cooldowns.find(std::string(p_cooldown_tag.utf8().get_data()));
		if (it != tag_battle_cooldowns.end()) {
			max_cd = std::max(max_cd, it->second);
		}
	}
	if (!p_skill_id.is_empty()) {
		const auto it = skill_battle_cooldowns.find(std::string(p_skill_id.utf8().get_data()));
		if (it != skill_battle_cooldowns.end()) {
			max_cd = std::max(max_cd, it->second);
		}
	}
	return max_cd;
}

int32_t BattlerState::get_skill_remaining_battle_cooldown(const godot::Ref<SkillData> &p_skill) const {
	if (!p_skill.is_valid()) {
		return 0;
	}
	if (p_skill->get_action_type() == ACTION_TYPE_PASSIVE || p_skill->get_action_type() == ACTION_TYPE_ITEM) {
		return 0;
	}
	return get_action_remaining_battle_cooldown(p_skill->get_skill_id(), p_skill->get_cooldown_tag());
}

void BattlerState::tick_battle_cooldowns_on_battle_end() {
	auto tick_map = [](std::unordered_map<std::string, int32_t> &p_map) {
		for (auto it = p_map.begin(); it != p_map.end();) {
			--it->second;
			if (it->second <= 0) {
				it = p_map.erase(it);
			} else {
				++it;
			}
		}
	};
	tick_map(skill_battle_cooldowns);
	tick_map(tag_battle_cooldowns);
}

godot::Dictionary BattlerState::get_battle_cooldowns_for_save() const {
	godot::Dictionary root;
	godot::Dictionary skills_dict;
	for (const auto &kv : skill_battle_cooldowns) {
		if (kv.second > 0) {
			skills_dict[godot::String::utf8(kv.first.c_str())] = kv.second;
		}
	}
	godot::Dictionary tags_dict;
	for (const auto &kv : tag_battle_cooldowns) {
		if (kv.second > 0) {
			tags_dict[godot::String::utf8(kv.first.c_str())] = kv.second;
		}
	}
	root["skills"] = skills_dict;
	root["tags"] = tags_dict;
	return root;
}

void BattlerState::restore_battle_cooldowns(const godot::Dictionary &p_dict) {
	skill_battle_cooldowns.clear();
	tag_battle_cooldowns.clear();
	if (p_dict.has("skills") && p_dict["skills"].get_type() == godot::Variant::DICTIONARY) {
		const godot::Dictionary sd = p_dict["skills"];
		const godot::Array keys = sd.keys();
		for (int64_t i = 0; i < keys.size(); ++i) {
			const godot::String k = godot::String(keys[i]).strip_edges();
			const int32_t v = std::clamp(static_cast<int32_t>(sd[keys[i]]), 0, 9);
			if (!k.is_empty() && v > 0) {
				skill_battle_cooldowns[std::string(k.utf8().get_data())] = v;
			}
		}
	}
	if (p_dict.has("tags") && p_dict["tags"].get_type() == godot::Variant::DICTIONARY) {
		const godot::Dictionary td = p_dict["tags"];
		const godot::Array keys = td.keys();
		for (int64_t i = 0; i < keys.size(); ++i) {
			const godot::String k = godot::String(keys[i]).strip_edges();
			const int32_t v = std::clamp(static_cast<int32_t>(td[keys[i]]), 0, 9);
			if (!k.is_empty() && v > 0) {
				tag_battle_cooldowns[std::string(k.utf8().get_data())] = v;
			}
		}
	}
}

bool BattlerState::can_use_skill(const godot::Ref<SkillData> &p_skill) const {
	if (!p_skill.is_valid() || !is_alive()) {
		return false;
	}
	// パッシブスキルはスキル画面から使用できない（常時効果が発動する）
	if (p_skill->get_action_type() == ACTION_TYPE_PASSIVE) {
		return false;
	}
	if (get_skill_remaining_cooldown(p_skill) > 0 || get_skill_remaining_battle_cooldown(p_skill) > 0) {
		return false;
	}
	const int32_t req_hp = get_effective_skill_hp_cost(p_skill);
	if (req_hp > 0 && current_hp <= req_hp) {
		return false;
	}
	const int32_t req_mp = get_effective_skill_mp_cost(p_skill);
	const double req_tp = get_effective_skill_tp_cost(p_skill);
	return current_mp >= req_mp && (current_tp + 1e-6) >= req_tp;
}

void BattlerState::tick_cooldowns_on_turn_end() {
	auto tick_map = [](std::unordered_map<std::string, CooldownEntry> &p_map) {
		for (auto it = p_map.begin(); it != p_map.end();) {
			if (it->second.just_set) {
				it->second.just_set = false;
				++it;
				continue;
			}
			--it->second.remaining;
			if (it->second.remaining <= 0) {
				it = p_map.erase(it);
			} else {
				++it;
			}
		}
	};
	tick_map(skill_cooldowns);
	tick_map(tag_cooldowns);
}

void BattlerState::add_or_refresh_modifier(const StatusModifier &p_modifier) {
	if (!is_alive() || p_modifier.modifier_id.is_empty() || p_modifier.stat_type == STAT_TYPE_NONE) {
		return;
	}
	for (auto &existing : active_modifiers) {
		if (existing.modifier_id == p_modifier.modifier_id) {
			existing = p_modifier;
			return;
		}
	}
	active_modifiers.push_back(p_modifier);
}

void BattlerState::apply_modifier(
		const godot::String &p_id,
		const godot::String &p_display_name,
		int32_t p_stat_type,
		double p_multiplier,
		int32_t p_flat_bonus,
		int32_t p_duration,
		bool p_just_applied,
		double p_flat_rate_bonus) {
	StatusModifier mod;
	mod.modifier_id = p_id;
	mod.display_name = p_display_name;
	mod.stat_type = p_stat_type;
	mod.multiplier = std::clamp(p_multiplier, 0.1, 5.0);
	mod.flat_bonus = p_flat_bonus;
	mod.flat_rate_bonus = p_flat_rate_bonus;
	mod.remaining_turns = std::max(1, p_duration);
	mod.just_applied = p_just_applied;
	add_or_refresh_modifier(mod);
}

bool BattlerState::remove_modifier(const godot::String &p_modifier_id) {
	const auto it = std::remove_if(
			active_modifiers.begin(),
			active_modifiers.end(),
			[&p_modifier_id](const StatusModifier &mod) {
				return mod.modifier_id == p_modifier_id;
			});
	if (it == active_modifiers.end()) {
		return false;
	}
	active_modifiers.erase(it, active_modifiers.end());
	return true;
}

void BattlerState::clear_modifiers() {
	active_modifiers.clear();
	active_status_effects.clear();
	clamp_resources_to_max();
}

std::vector<godot::String> BattlerState::tick_modifiers_on_turn_end() {
	std::vector<godot::Ref<StatusEffectData>> expired_data;
	std::vector<godot::String> persist_msgs;
	return tick_modifiers_on_turn_end_detailed(expired_data, persist_msgs);
}

std::vector<godot::String> BattlerState::tick_modifiers_on_turn_end_detailed(
		std::vector<godot::Ref<StatusEffectData>> &r_expired_statuses,
		std::vector<godot::String> &r_persist_messages) {
	std::vector<godot::String> expired_names;
	r_expired_statuses.clear();
	r_persist_messages.clear();

	// 単体モディファイアの経過
	for (auto &mod : active_modifiers) {
		if (mod.just_applied) {
			mod.just_applied = false;
			continue;
		}
		--mod.remaining_turns;
		if (mod.remaining_turns <= 0) {
			expired_names.push_back(mod.display_name.is_empty() ? mod.modifier_id : mod.display_name);
		}
	}
	active_modifiers.erase(
			std::remove_if(
					active_modifiers.begin(),
					active_modifiers.end(),
					[](const StatusModifier &mod) { return mod.remaining_turns <= 0; }),
			active_modifiers.end());

	// 状態異常データベース由来の状態異常のうち「自分の行動が終わった時」のみ経過
	std::vector<godot::String> status_expired = tick_status_effects_for_timing(
			STATUS_END_TIMING_AFTER_ACTION,
			r_expired_statuses,
			r_persist_messages);
	for (const auto &sn : status_expired) {
		expired_names.push_back(sn);
	}

	clamp_resources_to_max();
	return expired_names;
}

std::vector<godot::String> BattlerState::tick_status_effects_for_timing(
		int32_t p_end_timing,
		std::vector<godot::Ref<StatusEffectData>> &r_expired_statuses,
		std::vector<godot::String> &r_persist_messages) {
	std::vector<godot::String> expired_names;
	r_expired_statuses.clear();
	r_persist_messages.clear();

	for (auto &status : active_status_effects) {
		if (!status.data.is_valid()) {
			continue;
		}
		if (status.data->get_end_timing() != p_end_timing) {
			continue;
		}
		if (status.remaining_turns < 0) {
			if (!status.data->get_persist_message().is_empty()) {
				r_persist_messages.push_back(format_status_message(status.data->get_persist_message(), status.data->get_display_name()));
			}
			continue;
		}
		if (status.just_applied) {
			status.just_applied = false;
			if (!status.data->get_persist_message().is_empty()) {
				r_persist_messages.push_back(format_status_message(status.data->get_persist_message(), status.data->get_display_name()));
			}
			continue;
		}
		--status.remaining_turns;
		if (status.remaining_turns <= 0) {
			expired_names.push_back(status.data->get_display_name());
			r_expired_statuses.push_back(status.data);
		} else if (!status.data->get_persist_message().is_empty()) {
			r_persist_messages.push_back(format_status_message(status.data->get_persist_message(), status.data->get_display_name()));
		}
	}
	active_status_effects.erase(
			std::remove_if(
					active_status_effects.begin(),
					active_status_effects.end(),
					[](const ActiveStatusEffect &status) { return status.remaining_turns == 0; }),
			active_status_effects.end());

	clamp_resources_to_max();
	return expired_names;
}

godot::Array BattlerState::get_active_modifiers(bool p_include_hidden) const {
	godot::Array result;
	godot::PackedStringArray seen_ids;
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid()) {
			seen_ids.push_back(status.data->get_status_id());
			if (!p_include_hidden && status.data->get_is_hidden()) {
				continue;
			}
			godot::Dictionary dict;
			dict["status_id"] = status.data->get_status_id();
			dict["modifier_id"] = status.data->get_status_id();
			dict["display_name"] = status.data->get_display_name();
			dict["remaining_turns"] = status.remaining_turns;
			dict["is_permanent"] = (status.remaining_turns < 0);
			dict["is_auto_status"] = false;
			dict["is_hidden"] = status.data->get_is_hidden();
			dict["is_buff"] = !status.data->get_is_debuff();
			dict["is_debuff"] = status.data->get_is_debuff();
			dict["from_database"] = true;
			result.push_back(dict);
		}
	}
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		if (!st.is_valid() || seen_ids.has(st->get_status_id())) {
			continue;
		}
		if (!p_include_hidden && st->get_is_hidden()) {
			continue;
		}
		godot::Dictionary dict;
		dict["status_id"] = st->get_status_id();
		dict["modifier_id"] = st->get_status_id();
		dict["display_name"] = st->get_display_name();
		dict["remaining_turns"] = -1;
		dict["is_permanent"] = true;
		dict["is_auto_status"] = true;
		dict["is_hidden"] = st->get_is_hidden();
		dict["is_buff"] = !st->get_is_debuff();
		dict["is_debuff"] = st->get_is_debuff();
		dict["from_database"] = true;
		result.push_back(dict);
	}
	for (const auto &mod : active_modifiers) {
		if (mod.remaining_turns > 0) {
			result.push_back(mod.to_dictionary());
		}
	}
	return result;
}

godot::PackedStringArray BattlerState::remove_statuses_on_map_move() {
	godot::PackedStringArray removed_names;
	for (auto it = active_status_effects.begin(); it != active_status_effects.end();) {
		if (it->data.is_valid() && it->data->get_remove_on_map_move()) {
			removed_names.push_back(it->data->get_display_name());
			it = active_status_effects.erase(it);
		} else {
			++it;
		}
	}
	if (!removed_names.is_empty()) {
		clamp_resources_to_max(true);
	}
	return removed_names;
}

godot::PackedStringArray BattlerState::remove_statuses_on_battle_end() {
	godot::PackedStringArray removed_names;
	for (auto it = active_status_effects.begin(); it != active_status_effects.end();) {
		if (it->data.is_valid() && it->data->get_remove_on_battle_end()) {
			removed_names.push_back(it->data->get_display_name());
			it = active_status_effects.erase(it);
		} else {
			++it;
		}
	}
	if (!removed_names.is_empty()) {
		clamp_resources_to_max(true);
	}
	return removed_names;
}

void BattlerState::apply_turn_end_regeneration(int32_t &r_hp_delta, int32_t &r_mp_delta) {
	double tp_delta = 0.0;
	bool auto_revived = false;
	std::vector<godot::Ref<StatusEffectData>> auto_removed;
	apply_turn_end_regeneration_detailed(r_hp_delta, r_mp_delta, tp_delta, auto_revived, auto_removed);
}

void BattlerState::apply_turn_end_regeneration_detailed(
		int32_t &r_hp_delta,
		int32_t &r_mp_delta,
		double &r_tp_delta,
		bool &r_auto_revived,
		std::vector<godot::Ref<StatusEffectData>> &r_auto_removed_statuses) {
	r_hp_delta = 0;
	r_mp_delta = 0;
	r_tp_delta = 0.0;
	r_auto_revived = false;
	if (!is_alive()) {
		return;
	}

	const double max_hp_d = static_cast<double>(get_max_hp());
	const double max_mp_d = static_cast<double>(get_max_mp());
	const double max_tp_d = static_cast<double>(get_max_tp());
	const double lv_d = static_cast<double>(current_level);

	double total_hp_raw = 0.0;
	double total_mp_raw = 0.0;
	double total_tp_raw = 0.0;

	auto calc_elem_scale = [&](const godot::String &p_elem, int32_t p_absorb_mode) -> double {
		if (p_elem.is_empty()) {
			return 1.0;
		}
		const double s = 1.0 - get_element_resistance(p_elem);
		return (p_absorb_mode == ELEMENT_ABSORB_INVERT) ? s : std::max(0.0, s);
	};

	// 各プロファイルごとに設定された属性耐性を反映して自動回復・自動ダメージを合算
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double hp_val = static_cast<double>(p->get_hp_regen_flat())
				+ max_hp_d * p->get_hp_regen_max_hp_rate()
				+ lv_d * p->get_hp_regen_level_rate();
		if (hp_val != 0.0) {
			total_hp_raw += hp_val * calc_elem_scale(p->get_hp_regen_element_id(), p->get_hp_regen_absorb_mode());
		}

		const double mp_val = static_cast<double>(p->get_mp_regen_flat())
				+ max_mp_d * p->get_mp_regen_max_mp_rate()
				+ lv_d * p->get_mp_regen_level_rate();
		if (mp_val != 0.0) {
			total_mp_raw += mp_val * calc_elem_scale(p->get_mp_regen_element_id(), p->get_mp_regen_absorb_mode());
		}

		const double tp_val = p->get_tp_regen_flat()
				+ max_tp_d * p->get_tp_regen_max_tp_rate()
				+ lv_d * p->get_tp_regen_level_rate();
		if (tp_val != 0.0) {
			total_tp_raw += tp_val * calc_elem_scale(p->get_tp_regen_element_id(), p->get_tp_regen_absorb_mode());
		}
	});

	// 能力値依存能力値増減および状態効果量代入による HP/MP 自動回復（固定値）を加算
	total_hp_raw += collect_dependent_and_snapshot_bonus_for_stat(DEP_STAT_HP_REGEN_FLAT);
	total_mp_raw += collect_dependent_and_snapshot_bonus_for_stat(DEP_STAT_MP_REGEN_FLAT);

	const int32_t raw_hp = static_cast<int32_t>(std::lround(total_hp_raw));
	if (raw_hp > 0) {
		r_hp_delta = apply_heal(raw_hp);
	} else if (raw_hp < 0) {
		if (!is_invincible()) {
			r_hp_delta = -apply_damage_detailed(-raw_hp, r_auto_revived, r_auto_removed_statuses);
		}
	}

	if (!is_alive()) {
		return;
	}

	const int32_t raw_mp = static_cast<int32_t>(std::lround(total_mp_raw));
	if (raw_mp != 0) {
		if (raw_mp > 0 || !is_invincible()) {
			r_mp_delta = apply_mp_change(raw_mp);
		}
	}

	const double raw_tp = std::round(total_tp_raw * 10.0) / 10.0;
	if (raw_tp != 0.0) {
		if (raw_tp > 0.0 || !is_invincible()) {
			r_tp_delta = apply_tp_change(raw_tp);
		}
	}
}

void BattlerState::apply_on_hit_recovery(
		int32_t p_hp_damage_taken,
		int32_t &r_hp_delta,
		int32_t &r_mp_delta,
		double &r_tp_delta,
		bool &r_auto_revived,
		std::vector<godot::Ref<StatusEffectData>> &r_auto_removed_statuses) {
	r_hp_delta = 0;
	r_mp_delta = 0;
	r_tp_delta = 0.0;
	if (!is_alive()) {
		return;
	}

	const double max_hp_d = static_cast<double>(get_max_hp());
	const double max_mp_d = static_cast<double>(get_max_mp());
	const double max_tp_d = static_cast<double>(get_max_tp());
	const double lv_d = static_cast<double>(current_level);
	const double dmg_d = static_cast<double>(std::max(0, p_hp_damage_taken));

	double total_hp_raw = 0.0;
	double total_mp_raw = 0.0;
	double total_tp_raw = 0.0;

	auto calc_elem_scale = [&](const godot::String &p_elem, int32_t p_absorb_mode) -> double {
		if (p_elem.is_empty()) {
			return 1.0;
		}
		const double s = 1.0 - get_element_resistance(p_elem);
		return (p_absorb_mode == ELEMENT_ABSORB_INVERT) ? s : std::max(0.0, s);
	};

	// 被弾時HP/MP/TP回復（プラス=回復、マイナス=ダメージ、属性耐性高いほど減少・低いほど増加）
	for_each_profile([&](const godot::Ref<StatModifierProfile> &p) {
		const double hp_val = static_cast<double>(p->get_on_hit_hp_flat())
				+ max_hp_d * p->get_on_hit_hp_max_hp_rate()
				+ lv_d * p->get_on_hit_hp_level_rate();
		if (hp_val != 0.0) {
			total_hp_raw += hp_val * calc_elem_scale(p->get_on_hit_hp_element_id(), p->get_on_hit_hp_absorb_mode());
		}

		const double mp_val = static_cast<double>(p->get_on_hit_mp_flat())
				+ max_mp_d * p->get_on_hit_mp_max_mp_rate()
				+ lv_d * p->get_on_hit_mp_level_rate()
				+ dmg_d * p->get_on_hit_mp_damage_rate();
		if (mp_val != 0.0) {
			total_mp_raw += mp_val * calc_elem_scale(p->get_on_hit_mp_element_id(), p->get_on_hit_mp_absorb_mode());
		}

		const double tp_val = p->get_on_hit_tp_flat()
				+ max_tp_d * p->get_on_hit_tp_max_tp_rate()
				+ lv_d * p->get_on_hit_tp_level_rate();
		if (tp_val != 0.0) {
			total_tp_raw += tp_val * calc_elem_scale(p->get_on_hit_tp_element_id(), p->get_on_hit_tp_absorb_mode());
		}
	});

	const int32_t raw_hp = static_cast<int32_t>(std::lround(total_hp_raw));
	if (raw_hp > 0) {
		r_hp_delta = apply_heal(raw_hp);
	} else if (raw_hp < 0) {
		if (!is_invincible()) {
			bool sub_revived = false;
			r_hp_delta = -apply_damage_detailed(-raw_hp, sub_revived, r_auto_removed_statuses);
			if (sub_revived) {
				r_auto_revived = true;
			}
		}
	}

	if (!is_alive()) {
		return;
	}

	const int32_t raw_mp = static_cast<int32_t>(std::lround(total_mp_raw));
	if (raw_mp != 0) {
		if (raw_mp > 0 || !is_invincible()) {
			r_mp_delta = apply_mp_change(raw_mp);
		}
	}

	const double raw_tp = std::round(total_tp_raw * 10.0) / 10.0;
	if (raw_tp != 0.0) {
		if (raw_tp > 0.0 || !is_invincible()) {
			r_tp_delta = apply_tp_change(raw_tp);
		}
	}
}

bool BattlerState::is_alive() const { return current_hp > 0 && !escaped_from_battle; }
bool BattlerState::is_escaped() const { return escaped_from_battle; }
void BattlerState::set_escaped_from_battle(bool p_escaped) {
	escaped_from_battle = p_escaped;
	if (escaped_from_battle) {
		is_guarding = false;
		atb_gauge = 0.0;
	}
}
bool BattlerState::is_knocked_out() const { return current_hp <= 0 && !escaped_from_battle; }
void BattlerState::set_reward_multiplier(double p_mult) {
	const double clamped = std::clamp(p_mult, 0.0, 1.0);
	reward_multiplier = clamped;
	exp_reward_multiplier = clamped;
	gold_reward_multiplier = clamped;
}
double BattlerState::get_reward_multiplier() const { return exp_reward_multiplier; }
void BattlerState::set_exp_reward_multiplier(double p_mult) {
	exp_reward_multiplier = std::clamp(p_mult, 0.0, 1.0);
	reward_multiplier = exp_reward_multiplier;
}
double BattlerState::get_exp_reward_multiplier() const { return exp_reward_multiplier; }
void BattlerState::set_gold_reward_multiplier(double p_mult) {
	gold_reward_multiplier = std::clamp(p_mult, 0.0, 1.0);
}
double BattlerState::get_gold_reward_multiplier() const { return gold_reward_multiplier; }
void BattlerState::set_drop_disabled(bool p_disabled) { drop_disabled = p_disabled; }
bool BattlerState::is_drop_disabled() const { return drop_disabled; }
void BattlerState::set_steal_disabled(bool p_disabled) { steal_disabled = p_disabled; }
bool BattlerState::is_steal_disabled() const { return steal_disabled; }
void BattlerState::set_item_morph_disabled(bool p_disabled) { item_morph_disabled = p_disabled; }
bool BattlerState::is_item_morph_disabled() const { return item_morph_disabled; }
void BattlerState::set_has_been_stolen(bool p_stolen) { has_been_stolen = p_stolen; }
bool BattlerState::get_has_been_stolen() const { return has_been_stolen; }
void BattlerState::set_troop_slot_index(int32_t p_slot_index) { troop_slot_index = p_slot_index; }
int32_t BattlerState::get_troop_slot_index() const { return troop_slot_index; }

std::vector<WeaponFollowupTrigger> BattlerState::get_weapon_followup_triggers() const {
	std::vector<WeaponFollowupTrigger> triggers;
	std::unordered_set<std::string> seen_keys;

	auto push_trigger = [&](const std::string &p_key, const godot::Ref<StatModifierProfile> &p_profile) {
		if (!p_profile.is_valid()) {
			return;
		}
		if (seen_keys.find(p_key) != seen_keys.end()) {
			return;
		}
		const godot::String skill_id = p_profile->get_weapon_followup_skill_id().strip_edges();
		const double chance = p_profile->get_weapon_followup_skill_chance();
		if (skill_id.is_empty() || chance <= 0.0) {
			return;
		}
		seen_keys.insert(p_key);
		triggers.push_back({ p_key, skill_id, chance });
	};

	// 1. 通常付与中の状態異常（各状態につき1回）
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid()) {
			const std::string key = "status:" + std::string(status.data->get_status_id().utf8().get_data());
			push_trigger(key, status.data->get_stat_changes());
		}
	}

	// 2. 動的自動付与状態（各状態につき1回）
	const std::vector<godot::Ref<StatusEffectData>> auto_statuses = get_active_auto_status_data_list();
	for (const auto &st : auto_statuses) {
		if (!st.is_valid()) {
			continue;
		}
		const std::string key = "status:" + std::string(st->get_status_id().utf8().get_data());
		push_trigger(key, st->get_stat_changes());
	}

	// 3. 装備アイテム（スロット単位＝1個の装備につき1回のみ適用）
	const auto ordered_equips = get_ordered_equipped_entries();
	for (const auto &kv : ordered_equips) {
		if (!kv.second.is_valid()) {
			continue;
		}
		const std::string key = "equip:" + kv.first;
		push_trigger(key, kv.second->get_stat_changes());
	}

	// 4. 補助装備プロファイル（1エントリにつき1回）
	for (size_t i = 0; i < equipment_profiles.size(); ++i) {
		const std::string key = "extra_profile:" + std::to_string(i);
		push_trigger(key, equipment_profiles[i]);
	}

	// 5. 有効なパッシブスキル（各スキルにつき1回）
	for (int64_t i = 0; i < resolved_skills.size(); ++i) {
		const godot::Ref<SkillData> skill = resolved_skills[i];
		if (skill.is_valid() && skill->get_action_type() == ACTION_TYPE_PASSIVE && is_passive_skill_active(skill)) {
			const std::string key = "passive:" + std::string(skill->get_skill_id().utf8().get_data());
			push_trigger(key, skill->get_stat_changes());
		}
	}

	return triggers;
}
void BattlerState::transform_to(
		const godot::Ref<BattlerData> &p_new_data,
		int32_t p_hp_mp_mode,
		const godot::TypedArray<SkillData> &p_resolved_skills) {
	if (!p_new_data.is_valid()) {
		return;
	}
	const int32_t old_hp = current_hp;
	const int32_t old_max_hp = std::max(1, get_max_hp());
	const int32_t old_mp = current_mp;
	const int32_t old_max_mp = get_max_mp();

	source_data = p_new_data;
	current_level = std::max(1, p_new_data->get_level());
	resolved_skills = p_resolved_skills;
	full_heal_turn_counter = 0;
	full_heal_block_damage_accum = 0.0;
	max_shield = (team == BATTLE_TEAM_ENEMY) ? std::max(0, p_new_data->get_enemy_shield_max()) : 0;
	current_shield = max_shield;

	const int32_t new_max_hp = std::max(1, get_max_hp());
	const int32_t new_max_mp = get_max_mp();

	switch (p_hp_mp_mode) {
		case EnemyActionPattern::TRANSFORM_FULL_RECOVER:
			current_hp = new_max_hp;
			current_mp = new_max_mp;
			break;
		case EnemyActionPattern::TRANSFORM_KEEP_RATIO: {
			const double hp_ratio = static_cast<double>(old_hp) / static_cast<double>(old_max_hp);
			current_hp = std::clamp(static_cast<int32_t>(std::lround(hp_ratio * static_cast<double>(new_max_hp))), 1, new_max_hp);
			if (new_max_mp <= 0) {
				current_mp = 0;
			} else if (old_max_mp <= 0) {
				current_mp = 0;
			} else {
				const double mp_ratio = static_cast<double>(old_mp) / static_cast<double>(old_max_mp);
				current_mp = std::clamp(static_cast<int32_t>(std::lround(mp_ratio * static_cast<double>(new_max_mp))), 0, new_max_mp);
			}
			break;
		}
		case EnemyActionPattern::TRANSFORM_KEEP_VALUE:
		default:
			current_hp = std::clamp(old_hp, 1, new_max_hp);
			current_mp = std::clamp(old_mp, 0, new_max_mp);
			break;
	}

	clamp_resources_to_max(false);
}
bool BattlerState::get_is_guarding() const { return is_guarding; }
void BattlerState::set_is_guarding(bool p_guarding) { is_guarding = p_guarding; }
bool BattlerState::get_has_acted_this_turn() const { return has_acted_this_turn; }
void BattlerState::set_has_acted_this_turn(bool p_acted) { has_acted_this_turn = p_acted; }

void BattlerState::full_recover() {
	is_guarding = false;
	atb_gauge = 0.0;
	active_modifiers.clear();
	active_status_effects.clear();
	current_hp = get_max_hp();
	current_mp = get_max_mp();
	current_tp = static_cast<double>(get_max_tp());
}

int32_t BattlerState::change_hp_by_event(int32_t p_delta, bool p_allow_knockout) {
	if (p_delta == 0 || !is_alive()) {
		return 0;
	}
	const int32_t prev_hp = current_hp;
	if (p_delta > 0) {
		current_hp = std::min(get_max_hp(), current_hp + p_delta);
		return current_hp - prev_hp;
	}
	const int32_t min_hp = p_allow_knockout ? 0 : 1;
	current_hp = std::max(min_hp, current_hp + p_delta);
	if (current_hp == 0) {
		is_guarding = false;
		atb_gauge = 0.0;
		active_modifiers.clear();
		for (auto it = active_status_effects.begin(); it != active_status_effects.end();) {
			if (it->data.is_valid() && it->data->get_remove_on_death()) {
				it = active_status_effects.erase(it);
			} else {
				++it;
			}
		}
	}
	return current_hp - prev_hp;
}

int32_t BattlerState::change_mp_by_event(int32_t p_delta) {
	if (p_delta == 0) {
		return 0;
	}
	const int32_t prev_mp = current_mp;
	current_mp = std::clamp(current_mp + p_delta, 0, get_max_mp());
	return current_mp - prev_mp;
}

double BattlerState::change_tp_by_event(double p_delta) {
	if (p_delta == 0.0) {
		return 0.0;
	}
	const double prev_tp = current_tp;
	current_tp = std::clamp(current_tp + p_delta, 0.0, static_cast<double>(get_max_tp()));
	return current_tp - prev_tp;
}

godot::Array BattlerState::get_active_status_effects_for_save() const {
	godot::Array result;
	for (const auto &status : active_status_effects) {
		if (status.remaining_turns != 0 && status.data.is_valid() && !status.data->get_status_id().is_empty()) {
			godot::Dictionary d;
			d["status_id"] = status.data->get_status_id();
			d["remaining_turns"] = status.remaining_turns;
			if (!status.snapshots.empty()) {
				godot::Array snap_arr;
				for (const auto &snap : status.snapshots) {
					if (snap.target_stat != DEP_STAT_NONE && snap.value != 0.0) {
						godot::Dictionary sd;
						sd["target_stat"] = snap.target_stat;
						sd["value"] = snap.value;
						sd["rate"] = snap.rate;
						snap_arr.push_back(sd);
					}
				}
				if (!snap_arr.is_empty()) {
					d["snapshots"] = snap_arr;
					// 旧セーブ互換フィールド（1件目のみミラー出力）
					const godot::Dictionary first = snap_arr[0];
					d["snapshot_target_stat"] = first["target_stat"];
					d["snapshot_value"] = first["value"];
				}
			}
			result.push_back(d);
		}
	}
	return result;
}

void BattlerState::add_stolen_gold(int32_t p_amount) {
	if (p_amount > 0) {
		stolen_gold_amount += p_amount;
	}
}

int32_t BattlerState::get_stolen_gold_amount() const { return stolen_gold_amount; }
int32_t BattlerState::get_current_shield() const { return current_shield; }
int32_t BattlerState::get_max_shield() const { return max_shield; }
void BattlerState::set_current_shield(int32_t p_v) { current_shield = std::clamp(p_v, 0, std::max(0, max_shield)); }
void BattlerState::reset_shield_to_max() { current_shield = std::max(0, max_shield); }

int32_t BattlerState::get_full_heal_block_threshold() const {
	if (!source_data.is_valid()) {
		return 0;
	}
	return std::max(0, compute_leveled_value(source_data->get_enemy_full_heal_block_base(), source_data->get_enemy_full_heal_block_growth()));
}

int32_t BattlerState::get_full_heal_turn_counter() const { return full_heal_turn_counter; }
double BattlerState::get_full_heal_block_damage_accum() const { return full_heal_block_damage_accum; }

void BattlerState::record_full_heal_block_damage(int32_t p_hp_damage) {
	if (team != BATTLE_TEAM_ENEMY || p_hp_damage <= 0 || !source_data.is_valid()) {
		return;
	}
	if (source_data->get_enemy_auto_full_heal_interval() <= 0) {
		return;
	}
	const double resist = get_effective_full_heal_block_resistance();
	const double mult = std::max(0.0, 1.0 - resist);
	full_heal_block_damage_accum += static_cast<double>(p_hp_damage) * mult;
}

void BattlerState::advance_enemy_full_heal_turn(bool &r_triggered, bool &r_blocked, int32_t &r_healed_amount) {
	r_triggered = false;
	r_blocked = false;
	r_healed_amount = 0;
	if (team != BATTLE_TEAM_ENEMY || !is_alive() || !source_data.is_valid()) {
		return;
	}
	const int32_t interval = source_data->get_enemy_auto_full_heal_interval();
	if (interval <= 0) {
		return;
	}
	++full_heal_turn_counter;
	if (full_heal_turn_counter < interval) {
		return;
	}
	full_heal_turn_counter = 0;
	const int32_t threshold = get_full_heal_block_threshold();
	const bool blocked = (threshold > 0 && full_heal_block_damage_accum + 1e-6 >= static_cast<double>(threshold));
	// 成功・失敗を問わず蓄積ダメージを初期化
	full_heal_block_damage_accum = 0.0;
	if (blocked) {
		r_blocked = true;
		return;
	}
	const int32_t mhp = get_max_hp();
	const int32_t prev_hp = current_hp;
	if (current_hp < mhp) {
		current_hp = mhp;
	}
	r_healed_amount = std::max(0, current_hp - prev_hp);
	r_triggered = true;
}

int32_t BattlerState::apply_damage(int32_t p_amount) {
	bool dummy_revived = false;
	std::vector<godot::Ref<StatusEffectData>> dummy_removed;
	return apply_damage_detailed(p_amount, dummy_revived, dummy_removed);
}

int32_t BattlerState::apply_damage_detailed(
		int32_t p_amount,
		bool &r_auto_revived,
		std::vector<godot::Ref<StatusEffectData>> &r_auto_removed_statuses) {
	r_auto_revived = false;
	if (!is_alive() || p_amount <= 0) {
		return 0;
	}
	const int32_t prev_hp = current_hp;
	current_hp = std::max(0, current_hp - p_amount);
	if (current_hp == 0) {
		// 戦闘不能時自動蘇生チェック（発動時にその状態を自動解除）
		for (auto it = active_status_effects.begin(); it != active_status_effects.end(); ++it) {
			if (it->remaining_turns != 0 && it->data.is_valid() && it->data->get_auto_revive_enabled()) {
				const godot::Ref<StatusEffectData> rev_data = it->data;
				active_status_effects.erase(it);
				r_auto_removed_statuses.push_back(rev_data);

				const double heal_raw = static_cast<double>(rev_data->get_auto_revive_hp_flat())
						+ static_cast<double>(get_max_hp()) * rev_data->get_auto_revive_hp_rate()
						+ static_cast<double>(current_level) * rev_data->get_auto_revive_hp_level_rate();
				const int32_t revive_hp = std::clamp(std::max(1, static_cast<int32_t>(std::lround(heal_raw))), 1, get_max_hp());
				current_hp = revive_hp;
				r_auto_revived = true;
				clamp_resources_to_max();
				return prev_hp;
			}
		}

		// 自動蘇生なし：戦闘不能処理（remove_on_death == true の状態のみ自動解除）
		is_guarding = false;
		atb_gauge = 0.0;
		active_modifiers.clear();
		for (auto it = active_status_effects.begin(); it != active_status_effects.end();) {
			if (it->data.is_valid() && it->data->get_remove_on_death()) {
				r_auto_removed_statuses.push_back(it->data);
				it = active_status_effects.erase(it);
			} else {
				++it;
			}
		}
	}
	return prev_hp - current_hp;
}

void BattlerState::force_knockout(
		bool &r_auto_revived,
		std::vector<godot::Ref<StatusEffectData>> &r_auto_removed_statuses) {
	if (!is_alive()) {
		return;
	}
	apply_damage_detailed(current_hp, r_auto_revived, r_auto_removed_statuses);
}

int32_t BattlerState::apply_heal(int32_t p_amount) {
	return apply_heal_ex(p_amount, false);
}

int32_t BattlerState::apply_heal_ex(int32_t p_amount, bool p_allow_overheal) {
	if (!is_alive() || p_amount <= 0) {
		return 0;
	}
	const int32_t max_hp = get_max_hp();
	const int32_t prev_hp = current_hp;
	if (p_allow_overheal) {
		// 仕様: 使用時点ですでに最大値を超えている場合は回復処理を行わない（変動なし）
		if (current_hp > max_hp) {
			return 0;
		}
		current_hp = std::min(9999999, current_hp + p_amount);
		return current_hp - prev_hp;
	}
	if (current_hp >= max_hp) {
		return 0;
	}
	current_hp = std::min(max_hp, current_hp + p_amount);
	return current_hp - prev_hp;
}

int32_t BattlerState::revive(int32_t p_hp_amount) {
	if (is_alive() || escaped_from_battle) {
		return 0;
	}
	current_hp = std::clamp(std::max(1, p_hp_amount), 1, get_max_hp());
	is_guarding = false;
	atb_gauge = 0.0;
	return current_hp;
}

int32_t BattlerState::apply_mp_change(int32_t p_delta) {
	return apply_mp_change_ex(p_delta, false);
}

int32_t BattlerState::apply_mp_change_ex(int32_t p_delta, bool p_allow_overheal) {
	if (!is_alive() || p_delta == 0) {
		return 0;
	}
	const int32_t max_mp = get_max_mp();
	const int32_t prev_mp = current_mp;
	if (p_delta > 0) {
		if (p_allow_overheal) {
			if (current_mp > max_mp) {
				return 0;
			}
			current_mp = std::min(999999, current_mp + p_delta);
			return current_mp - prev_mp;
		}
		if (current_mp >= max_mp) {
			return 0;
		}
		current_mp = std::min(max_mp, current_mp + p_delta);
		return current_mp - prev_mp;
	}
	current_mp = std::max(0, current_mp + p_delta);
	return current_mp - prev_mp;
}

double BattlerState::apply_tp_change(double p_delta) {
	return apply_tp_change_ex(p_delta, false);
}

double BattlerState::apply_tp_change_ex(double p_delta, bool p_allow_overheal) {
	if (!is_alive() || p_delta == 0.0) {
		return 0.0;
	}
	const double max_tp = static_cast<double>(get_max_tp());
	const double prev_tp = current_tp;
	if (p_delta > 0.0) {
		if (p_allow_overheal) {
			if (current_tp > max_tp + 1e-6) {
				return 0.0;
			}
			current_tp = std::min(99999.0, current_tp + p_delta);
			return current_tp - prev_tp;
		}
		if (current_tp >= max_tp - 1e-6) {
			return 0.0;
		}
		current_tp = std::min(max_tp, current_tp + p_delta);
		return current_tp - prev_tp;
	}
	current_tp = std::max(0.0, current_tp + p_delta);
	return current_tp - prev_tp;
}

bool BattlerState::can_pay_cost(int32_t p_mp_cost, double p_tp_cost) const {
	const int32_t effective_mp = get_effective_mp_cost(p_mp_cost);
	return current_mp >= effective_mp && (current_tp + 1e-6) >= p_tp_cost;
}

int32_t BattlerState::consume_hp(int32_t p_amount) {
	if (p_amount <= 0 || !is_alive()) {
		return 0;
	}
	const int32_t prev_hp = current_hp;
	// 戦闘不能にならないよう最低HP1を残す（使用可否判定でも current_hp > req_hp を要求）
	current_hp = std::max(1, current_hp - p_amount);
	return prev_hp - current_hp;
}

int32_t BattlerState::consume_mp(int32_t p_amount) {
	if (p_amount <= 0) {
		return 0;
	}
	const int32_t prev_mp = current_mp;
	current_mp = std::max(0, current_mp - p_amount);
	return prev_mp - current_mp;
}

double BattlerState::consume_tp(double p_amount) {
	if (p_amount <= 0.0) {
		return 0.0;
	}
	const double prev_tp = current_tp;
	current_tp = std::max(0.0, current_tp - p_amount);
	return prev_tp - current_tp;
}

double BattlerState::add_tp(double p_amount) {
	if (!is_alive() || p_amount <= 0.0) {
		return 0.0;
	}
	const double scaled_amount = std::max(0.0, p_amount * get_effective_tp_charge_rate());
	if (scaled_amount <= 0.0) {
		return 0.0;
	}
	const double max_tp_d = static_cast<double>(get_max_tp());
	if (current_tp >= max_tp_d - 1e-6) {
		return 0.0;
	}
	const double prev_tp = current_tp;
	current_tp = std::min(max_tp_d, current_tp + scaled_amount);
	return current_tp - prev_tp;
}

double BattlerState::get_atb_gauge() const { return atb_gauge; }
double BattlerState::get_atb_ratio() const { return std::clamp(atb_gauge / ATB_MAX_GAUGE, 0.0, 1.0); }
bool BattlerState::is_atb_ready() const { return is_alive() && atb_gauge >= ATB_MAX_GAUGE; }

void BattlerState::advance_atb(double p_delta, double p_speed_scale) {
	if (!is_alive() || p_delta <= 0.0 || p_speed_scale <= 0.0) {
		return;
	}
	constexpr double BASE_ATB_RATE = 2.0;
	const double increment = static_cast<double>(get_effective_agility()) * BASE_ATB_RATE * p_speed_scale * p_delta;
	atb_gauge = std::min(ATB_MAX_GAUGE, atb_gauge + increment);
}

void BattlerState::reset_atb() { atb_gauge = 0.0; }
void BattlerState::set_atb_gauge_full() {
	if (is_alive()) {
		atb_gauge = ATB_MAX_GAUGE;
	}
}

godot::Dictionary BattlerState::to_snapshot_dictionary() const {
	godot::Dictionary dict;
	dict["instance_id"] = instance_id;
	dict["team"] = team;
	dict["display_name"] = get_display_name();
	dict["level"] = current_level;
	dict["experience"] = get_experience();
	dict["next_level_exp"] = get_required_exp_for_next_level();
	dict["hp"] = current_hp;
	dict["max_hp"] = get_max_hp();
	dict["mp"] = current_mp;
	dict["max_mp"] = get_max_mp();
	dict["tp"] = current_tp;
	dict["max_tp"] = get_max_tp();
	dict["attack"] = get_effective_attack();
	dict["defense"] = get_effective_defense();
	dict["magic_attack"] = get_effective_magic_attack();
	dict["magic_defense"] = get_effective_magic_defense();
	dict["agility"] = get_effective_agility();
	dict["action_priority"] = get_effective_action_priority();
	dict["custom_stat_1"] = get_effective_custom_stat_1();
	dict["custom_stat_2"] = get_effective_custom_stat_2();
	dict["custom_stat_3"] = get_effective_custom_stat_3();
	dict["custom_stat_4"] = get_effective_custom_stat_4();
	dict["custom_stat_5"] = get_effective_custom_stat_5();
	dict["hit_rate"] = get_effective_hit_rate();
	dict["evasion_rate"] = get_effective_evasion_rate();
	dict["critical_rate"] = get_effective_critical_rate();
	dict["guard_rate"] = get_effective_guard_rate();
	dict["physical_damage_bonus_rate"] = get_effective_physical_damage_bonus_rate();
	dict["magic_damage_bonus_rate"] = get_effective_magic_damage_bonus_rate();
	dict["heal_bonus_rate"] = get_effective_heal_bonus_rate();
	dict["item_effect_rate"] = get_effective_item_effect_rate();
	dict["hp_cost_reduction_rate"] = get_effective_hp_cost_reduction_rate();
	dict["mp_cost_reduction_rate"] = get_effective_mp_cost_reduction_rate();
	dict["tp_charge_rate"] = get_effective_tp_charge_rate();
	dict["target_weight"] = get_effective_target_weight();
	dict["atb_gauge"] = atb_gauge;
	dict["atb_ratio"] = get_atb_ratio();
	dict["is_guarding"] = is_guarding;
	dict["is_alive"] = is_alive();
	dict["is_escaped"] = escaped_from_battle;
	dict["reward_multiplier"] = exp_reward_multiplier;
	dict["exp_reward_multiplier"] = exp_reward_multiplier;
	dict["gold_reward_multiplier"] = gold_reward_multiplier;
	dict["captured_skill_id"] = captured_skill_id;
	dict["captured_enemy_name"] = captured_enemy_name;
	dict["is_metal_body"] = is_metal_body();
	dict["current_shield"] = current_shield;
	dict["max_shield"] = max_shield;
	dict["stolen_gold_amount"] = stolen_gold_amount;
	dict["full_heal_turn_counter"] = full_heal_turn_counter;
	dict["full_heal_block_damage_accum"] = full_heal_block_damage_accum;
	dict["modifiers"] = get_active_modifiers();
	return dict;
}

} // namespace hrpg
