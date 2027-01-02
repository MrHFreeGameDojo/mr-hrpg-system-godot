#include "game_system_database.h"

#include <algorithm>
#include <cmath>

namespace hrpg {

// ============================================================================
// SummonLimitEntry
// ============================================================================

void SummonLimitEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_tag_name", "tag"), &SummonLimitEntry::set_tag_name);
	ClassDB::bind_method(D_METHOD("get_tag_name"), &SummonLimitEntry::get_tag_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "tag_name"), "set_tag_name", "get_tag_name");

	ClassDB::bind_method(D_METHOD("set_max_count", "count"), &SummonLimitEntry::set_max_count);
	ClassDB::bind_method(D_METHOD("get_max_count"), &SummonLimitEntry::get_max_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "max_count", PROPERTY_HINT_RANGE, "0,9999,1"), "set_max_count", "get_max_count");
}

void SummonLimitEntry::set_tag_name(const godot::String &p_tag) { tag_name = p_tag.strip_edges(); }
godot::String SummonLimitEntry::get_tag_name() const { return tag_name; }
void SummonLimitEntry::set_max_count(int32_t p_count) { max_count = std::max(0, p_count); }
int32_t SummonLimitEntry::get_max_count() const { return max_count; }

// ============================================================================
// ItemPossessionTagLimitEntry
// ============================================================================

void ItemPossessionTagLimitEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_tag_name", "tag"), &ItemPossessionTagLimitEntry::set_tag_name);
	ClassDB::bind_method(D_METHOD("get_tag_name"), &ItemPossessionTagLimitEntry::get_tag_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "tag_name"), "set_tag_name", "get_tag_name");

	ClassDB::bind_method(D_METHOD("set_max_count", "count"), &ItemPossessionTagLimitEntry::set_max_count);
	ClassDB::bind_method(D_METHOD("get_max_count"), &ItemPossessionTagLimitEntry::get_max_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "max_count", PROPERTY_HINT_RANGE, "0,999999,1"), "set_max_count", "get_max_count");
}

void ItemPossessionTagLimitEntry::set_tag_name(const godot::String &p_tag) { tag_name = p_tag.strip_edges(); }
godot::String ItemPossessionTagLimitEntry::get_tag_name() const { return tag_name; }
void ItemPossessionTagLimitEntry::set_max_count(int32_t p_count) { max_count = std::clamp(p_count, 0, 999999); }
int32_t ItemPossessionTagLimitEntry::get_max_count() const { return max_count; }

// ============================================================================
// ShopCurrencyEntry
// ============================================================================

void ShopCurrencyEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_target_id", "id"), &ShopCurrencyEntry::set_target_id);
	ClassDB::bind_method(D_METHOD("get_target_id"), &ShopCurrencyEntry::get_target_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "target_id"), "set_target_id", "get_target_id");

	ClassDB::bind_method(D_METHOD("set_unit", "unit"), &ShopCurrencyEntry::set_unit);
	ClassDB::bind_method(D_METHOD("get_unit"), &ShopCurrencyEntry::get_unit);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "unit"), "set_unit", "get_unit");
}

void ShopCurrencyEntry::set_target_id(const godot::String &p_id) { target_id = p_id.strip_edges(); }
godot::String ShopCurrencyEntry::get_target_id() const { return target_id; }
void ShopCurrencyEntry::set_unit(const godot::String &p_unit) { unit = p_unit.strip_edges(); }
godot::String ShopCurrencyEntry::get_unit() const { return unit; }

// ============================================================================
// GameSystemDatabase
// ============================================================================

void GameSystemDatabase::_bind_methods() {
	using namespace godot;

	ADD_GROUP("Game Info", "");

	ClassDB::bind_method(D_METHOD("set_game_name", "name"), &GameSystemDatabase::set_game_name);
	ClassDB::bind_method(D_METHOD("get_game_name"), &GameSystemDatabase::get_game_name);
	ADD_PROPERTY(
			PropertyInfo(Variant::STRING, "game_name"),
			"set_game_name",
			"get_game_name");

	ClassDB::bind_method(D_METHOD("set_game_version_major", "major"), &GameSystemDatabase::set_game_version_major);
	ClassDB::bind_method(D_METHOD("get_game_version_major"), &GameSystemDatabase::get_game_version_major);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "game_version_major", PROPERTY_HINT_RANGE, "0,999999,1"),
			"set_game_version_major",
			"get_game_version_major");

	ClassDB::bind_method(D_METHOD("set_game_version_minor", "minor"), &GameSystemDatabase::set_game_version_minor);
	ClassDB::bind_method(D_METHOD("get_game_version_minor"), &GameSystemDatabase::get_game_version_minor);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "game_version_minor", PROPERTY_HINT_RANGE, "0,999999,1"),
			"set_game_version_minor",
			"get_game_version_minor");

	ClassDB::bind_method(D_METHOD("set_game_version_sub", "sub"), &GameSystemDatabase::set_game_version_sub);
	ClassDB::bind_method(D_METHOD("get_game_version_sub"), &GameSystemDatabase::get_game_version_sub);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "game_version_sub", PROPERTY_HINT_RANGE, "0,999999,1"),
			"set_game_version_sub",
			"get_game_version_sub");

	ClassDB::bind_method(D_METHOD("set_game_version_prefix", "prefix"), &GameSystemDatabase::set_game_version_prefix);
	ClassDB::bind_method(D_METHOD("get_game_version_prefix"), &GameSystemDatabase::get_game_version_prefix);
	ADD_PROPERTY(
			PropertyInfo(Variant::STRING, "game_version_prefix"),
			"set_game_version_prefix",
			"get_game_version_prefix");

	ClassDB::bind_method(D_METHOD("set_game_version_suffix", "suffix"), &GameSystemDatabase::set_game_version_suffix);
	ClassDB::bind_method(D_METHOD("get_game_version_suffix"), &GameSystemDatabase::get_game_version_suffix);
	ADD_PROPERTY(
			PropertyInfo(Variant::STRING, "game_version_suffix"),
			"set_game_version_suffix",
			"get_game_version_suffix");

	ClassDB::bind_method(D_METHOD("set_game_version_id", "id"), &GameSystemDatabase::set_game_version_id);
	ClassDB::bind_method(D_METHOD("get_game_version_id"), &GameSystemDatabase::get_game_version_id);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "game_version_id", PROPERTY_HINT_RANGE, "0,2147483647,1"),
			"set_game_version_id",
			"get_game_version_id");

	ClassDB::bind_method(D_METHOD("format_game_version_string"), &GameSystemDatabase::format_game_version_string);

	ClassDB::bind_method(D_METHOD("set_credits_staff_roll_id", "id"), &GameSystemDatabase::set_credits_staff_roll_id);
	ClassDB::bind_method(D_METHOD("get_credits_staff_roll_id"), &GameSystemDatabase::get_credits_staff_roll_id);
	ADD_PROPERTY(
			PropertyInfo(Variant::STRING, "credits_staff_roll_id"),
			"set_credits_staff_roll_id",
			"get_credits_staff_roll_id");

	ADD_GROUP("Battle System", "");

	ClassDB::bind_method(D_METHOD("set_battle_mode", "mode"), &GameSystemDatabase::set_battle_mode);
	ClassDB::bind_method(D_METHOD("get_battle_mode"), &GameSystemDatabase::get_battle_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "battle_mode", PROPERTY_HINT_ENUM, "TurnBased:0,ATB:1"),
			"set_battle_mode",
			"get_battle_mode");

	ClassDB::bind_method(D_METHOD("set_atb_speed_scale", "scale"), &GameSystemDatabase::set_atb_speed_scale);
	ClassDB::bind_method(D_METHOD("get_atb_speed_scale"), &GameSystemDatabase::get_atb_speed_scale);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "atb_speed_scale", PROPERTY_HINT_RANGE, "0.1,10.0,0.1"),
			"set_atb_speed_scale",
			"get_atb_speed_scale");

	ClassDB::bind_method(D_METHOD("set_atb_wait_during_input", "wait"), &GameSystemDatabase::set_atb_wait_during_input);
	ClassDB::bind_method(D_METHOD("get_atb_wait_during_input"), &GameSystemDatabase::get_atb_wait_during_input);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "atb_wait_during_input"),
			"set_atb_wait_during_input",
			"get_atb_wait_during_input");

	ClassDB::bind_method(D_METHOD("set_guard_damage_reduction_rate", "rate"), &GameSystemDatabase::set_guard_damage_reduction_rate);
	ClassDB::bind_method(D_METHOD("get_guard_damage_reduction_rate"), &GameSystemDatabase::get_guard_damage_reduction_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "guard_damage_reduction_rate", PROPERTY_HINT_RANGE, "0.0,1.0,0.01"),
			"set_guard_damage_reduction_rate",
			"get_guard_damage_reduction_rate");

	ClassDB::bind_method(D_METHOD("set_keep_learned_skills_after_battle", "keep"), &GameSystemDatabase::set_keep_learned_skills_after_battle);
	ClassDB::bind_method(D_METHOD("get_keep_learned_skills_after_battle"), &GameSystemDatabase::get_keep_learned_skills_after_battle);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "keep_learned_skills_after_battle"),
			"set_keep_learned_skills_after_battle",
			"get_keep_learned_skills_after_battle");

	ClassDB::bind_method(D_METHOD("set_preemptive_strike_enabled", "enabled"), &GameSystemDatabase::set_preemptive_strike_enabled);
	ClassDB::bind_method(D_METHOD("get_preemptive_strike_enabled"), &GameSystemDatabase::get_preemptive_strike_enabled);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "preemptive_strike_enabled"),
			"set_preemptive_strike_enabled",
			"get_preemptive_strike_enabled");

	ClassDB::bind_method(D_METHOD("set_disable_escape_on_surprise", "enabled"), &GameSystemDatabase::set_disable_escape_on_surprise);
	ClassDB::bind_method(D_METHOD("get_disable_escape_on_surprise"), &GameSystemDatabase::get_disable_escape_on_surprise);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "disable_escape_on_surprise"),
			"set_disable_escape_on_surprise",
			"get_disable_escape_on_surprise");

	ClassDB::bind_method(D_METHOD("set_base_preemptive_rate", "rate"), &GameSystemDatabase::set_base_preemptive_rate);
	ClassDB::bind_method(D_METHOD("get_base_preemptive_rate"), &GameSystemDatabase::get_base_preemptive_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "base_preemptive_rate", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"),
			"set_base_preemptive_rate",
			"get_base_preemptive_rate");

	ClassDB::bind_method(D_METHOD("set_base_surprise_rate", "rate"), &GameSystemDatabase::set_base_surprise_rate);
	ClassDB::bind_method(D_METHOD("get_base_surprise_rate"), &GameSystemDatabase::get_base_surprise_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "base_surprise_rate", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"),
			"set_base_surprise_rate",
			"get_base_surprise_rate");

	ClassDB::bind_method(D_METHOD("set_ko_member_exp_rate", "rate"), &GameSystemDatabase::set_ko_member_exp_rate);
	ClassDB::bind_method(D_METHOD("get_ko_member_exp_rate"), &GameSystemDatabase::get_ko_member_exp_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "ko_member_exp_rate", PROPERTY_HINT_RANGE, "0.0,10.0,0.01"),
			"set_ko_member_exp_rate",
			"get_ko_member_exp_rate");

	ClassDB::bind_method(D_METHOD("set_reserve_member_exp_rate", "rate"), &GameSystemDatabase::set_reserve_member_exp_rate);
	ClassDB::bind_method(D_METHOD("get_reserve_member_exp_rate"), &GameSystemDatabase::get_reserve_member_exp_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "reserve_member_exp_rate", PROPERTY_HINT_RANGE, "0.0,10.0,0.01"),
			"set_reserve_member_exp_rate",
			"get_reserve_member_exp_rate");

	ADD_GROUP("Party & Startup Event", "");

	ClassDB::bind_method(D_METHOD("set_max_party_members", "count"), &GameSystemDatabase::set_max_party_members);
	ClassDB::bind_method(D_METHOD("get_max_party_members"), &GameSystemDatabase::get_max_party_members);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "max_party_members", PROPERTY_HINT_RANGE, "1,10,1"),
			"set_max_party_members",
			"get_max_party_members");

	ClassDB::bind_method(D_METHOD("set_max_possession_count", "count"), &GameSystemDatabase::set_max_possession_count);
	ClassDB::bind_method(D_METHOD("get_max_possession_count"), &GameSystemDatabase::get_max_possession_count);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "max_possession_count", PROPERTY_HINT_RANGE, "1,999999,1"),
			"set_max_possession_count",
			"get_max_possession_count");

	ClassDB::bind_method(D_METHOD("set_game_start_event_commands", "commands"), &GameSystemDatabase::set_game_start_event_commands);
	ClassDB::bind_method(D_METHOD("get_game_start_event_commands"), &GameSystemDatabase::get_game_start_event_commands);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "game_start_event_commands"),
			"set_game_start_event_commands",
			"get_game_start_event_commands");

	ADD_GROUP("Initial Position", "");

	ClassDB::bind_method(D_METHOD("set_start_map_id", "id"), &GameSystemDatabase::set_start_map_id);
	ClassDB::bind_method(D_METHOD("get_start_map_id"), &GameSystemDatabase::get_start_map_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "start_map_id"), "set_start_map_id", "get_start_map_id");

	ClassDB::bind_method(D_METHOD("set_start_pos_x", "x"), &GameSystemDatabase::set_start_pos_x);
	ClassDB::bind_method(D_METHOD("get_start_pos_x"), &GameSystemDatabase::get_start_pos_x);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "start_pos_x"), "set_start_pos_x", "get_start_pos_x");

	ClassDB::bind_method(D_METHOD("set_start_pos_y", "y"), &GameSystemDatabase::set_start_pos_y);
	ClassDB::bind_method(D_METHOD("get_start_pos_y"), &GameSystemDatabase::get_start_pos_y);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "start_pos_y"), "set_start_pos_y", "get_start_pos_y");

	ADD_GROUP("Vehicles", "");

	ClassDB::bind_method(D_METHOD("set_ship_walk_graphic_path", "path"), &GameSystemDatabase::set_ship_walk_graphic_path);
	ClassDB::bind_method(D_METHOD("get_ship_walk_graphic_path"), &GameSystemDatabase::get_ship_walk_graphic_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "ship_walk_graphic_path"), "set_ship_walk_graphic_path", "get_ship_walk_graphic_path");

	ClassDB::bind_method(D_METHOD("set_ship_start_map_id", "id"), &GameSystemDatabase::set_ship_start_map_id);
	ClassDB::bind_method(D_METHOD("get_ship_start_map_id"), &GameSystemDatabase::get_ship_start_map_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "ship_start_map_id"), "set_ship_start_map_id", "get_ship_start_map_id");

	ClassDB::bind_method(D_METHOD("set_ship_start_pos_x", "x"), &GameSystemDatabase::set_ship_start_pos_x);
	ClassDB::bind_method(D_METHOD("get_ship_start_pos_x"), &GameSystemDatabase::get_ship_start_pos_x);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "ship_start_pos_x"), "set_ship_start_pos_x", "get_ship_start_pos_x");

	ClassDB::bind_method(D_METHOD("set_ship_start_pos_y", "y"), &GameSystemDatabase::set_ship_start_pos_y);
	ClassDB::bind_method(D_METHOD("get_ship_start_pos_y"), &GameSystemDatabase::get_ship_start_pos_y);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "ship_start_pos_y"), "set_ship_start_pos_y", "get_ship_start_pos_y");

	ClassDB::bind_method(D_METHOD("set_airship_walk_graphic_path", "path"), &GameSystemDatabase::set_airship_walk_graphic_path);
	ClassDB::bind_method(D_METHOD("get_airship_walk_graphic_path"), &GameSystemDatabase::get_airship_walk_graphic_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "airship_walk_graphic_path"), "set_airship_walk_graphic_path", "get_airship_walk_graphic_path");

	ClassDB::bind_method(D_METHOD("set_airship_start_map_id", "id"), &GameSystemDatabase::set_airship_start_map_id);
	ClassDB::bind_method(D_METHOD("get_airship_start_map_id"), &GameSystemDatabase::get_airship_start_map_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "airship_start_map_id"), "set_airship_start_map_id", "get_airship_start_map_id");

	ClassDB::bind_method(D_METHOD("set_airship_start_pos_x", "x"), &GameSystemDatabase::set_airship_start_pos_x);
	ClassDB::bind_method(D_METHOD("get_airship_start_pos_x"), &GameSystemDatabase::get_airship_start_pos_x);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "airship_start_pos_x"), "set_airship_start_pos_x", "get_airship_start_pos_x");

	ClassDB::bind_method(D_METHOD("set_airship_start_pos_y", "y"), &GameSystemDatabase::set_airship_start_pos_y);
	ClassDB::bind_method(D_METHOD("get_airship_start_pos_y"), &GameSystemDatabase::get_airship_start_pos_y);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "airship_start_pos_y"), "set_airship_start_pos_y", "get_airship_start_pos_y");

	ADD_GROUP("Audio", "");

	ClassDB::bind_method(D_METHOD("set_title_bgm_id", "id"), &GameSystemDatabase::set_title_bgm_id);
	ClassDB::bind_method(D_METHOD("get_title_bgm_id"), &GameSystemDatabase::get_title_bgm_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "title_bgm_id"), "set_title_bgm_id", "get_title_bgm_id");

	ClassDB::bind_method(D_METHOD("set_battle_bgm_id", "id"), &GameSystemDatabase::set_battle_bgm_id);
	ClassDB::bind_method(D_METHOD("get_battle_bgm_id"), &GameSystemDatabase::get_battle_bgm_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "battle_bgm_id"), "set_battle_bgm_id", "get_battle_bgm_id");

	ClassDB::bind_method(D_METHOD("set_victory_me_id", "id"), &GameSystemDatabase::set_victory_me_id);
	ClassDB::bind_method(D_METHOD("get_victory_me_id"), &GameSystemDatabase::get_victory_me_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "victory_me_id"), "set_victory_me_id", "get_victory_me_id");

	ClassDB::bind_method(D_METHOD("set_victory_bgm_id", "id"), &GameSystemDatabase::set_victory_bgm_id);
	ClassDB::bind_method(D_METHOD("get_victory_bgm_id"), &GameSystemDatabase::get_victory_bgm_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "victory_bgm_id"), "set_victory_bgm_id", "get_victory_bgm_id");

	ClassDB::bind_method(D_METHOD("set_gameover_me_id", "id"), &GameSystemDatabase::set_gameover_me_id);
	ClassDB::bind_method(D_METHOD("get_gameover_me_id"), &GameSystemDatabase::get_gameover_me_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "gameover_me_id"), "set_gameover_me_id", "get_gameover_me_id");

	ClassDB::bind_method(D_METHOD("set_gameover_bgm_id", "id"), &GameSystemDatabase::set_gameover_bgm_id);
	ClassDB::bind_method(D_METHOD("get_gameover_bgm_id"), &GameSystemDatabase::get_gameover_bgm_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "gameover_bgm_id"), "set_gameover_bgm_id", "get_gameover_bgm_id");

	ClassDB::bind_method(D_METHOD("set_cursor_se_id", "id"), &GameSystemDatabase::set_cursor_se_id);
	ClassDB::bind_method(D_METHOD("get_cursor_se_id"), &GameSystemDatabase::get_cursor_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "cursor_se_id"), "set_cursor_se_id", "get_cursor_se_id");

	ClassDB::bind_method(D_METHOD("set_ok_se_id", "id"), &GameSystemDatabase::set_ok_se_id);
	ClassDB::bind_method(D_METHOD("get_ok_se_id"), &GameSystemDatabase::get_ok_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "ok_se_id"), "set_ok_se_id", "get_ok_se_id");

	ClassDB::bind_method(D_METHOD("set_cancel_se_id", "id"), &GameSystemDatabase::set_cancel_se_id);
	ClassDB::bind_method(D_METHOD("get_cancel_se_id"), &GameSystemDatabase::get_cancel_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "cancel_se_id"), "set_cancel_se_id", "get_cancel_se_id");

	ClassDB::bind_method(D_METHOD("set_buzzer_se_id", "id"), &GameSystemDatabase::set_buzzer_se_id);
	ClassDB::bind_method(D_METHOD("get_buzzer_se_id"), &GameSystemDatabase::get_buzzer_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "buzzer_se_id"), "set_buzzer_se_id", "get_buzzer_se_id");

	ClassDB::bind_method(D_METHOD("set_save_se_id", "id"), &GameSystemDatabase::set_save_se_id);
	ClassDB::bind_method(D_METHOD("get_save_se_id"), &GameSystemDatabase::get_save_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "save_se_id"), "set_save_se_id", "get_save_se_id");

	ClassDB::bind_method(D_METHOD("set_load_se_id", "id"), &GameSystemDatabase::set_load_se_id);
	ClassDB::bind_method(D_METHOD("get_load_se_id"), &GameSystemDatabase::get_load_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "load_se_id"), "set_load_se_id", "get_load_se_id");

	ClassDB::bind_method(D_METHOD("set_save_delete_se_id", "id"), &GameSystemDatabase::set_save_delete_se_id);
	ClassDB::bind_method(D_METHOD("get_save_delete_se_id"), &GameSystemDatabase::get_save_delete_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "save_delete_se_id"), "set_save_delete_se_id", "get_save_delete_se_id");

	ClassDB::bind_method(D_METHOD("set_equip_se_id", "id"), &GameSystemDatabase::set_equip_se_id);
	ClassDB::bind_method(D_METHOD("get_equip_se_id"), &GameSystemDatabase::get_equip_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "equip_se_id"), "set_equip_se_id", "get_equip_se_id");

	ClassDB::bind_method(D_METHOD("set_shop_se_id", "id"), &GameSystemDatabase::set_shop_se_id);
	ClassDB::bind_method(D_METHOD("get_shop_se_id"), &GameSystemDatabase::get_shop_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "shop_se_id"), "set_shop_se_id", "get_shop_se_id");

#define BIND_SYS_STR_PROP(name)                                                                  \
	ClassDB::bind_method(D_METHOD("set_" #name, "val"), &GameSystemDatabase::set_##name);        \
	ClassDB::bind_method(D_METHOD("get_" #name), &GameSystemDatabase::get_##name);               \
	ADD_PROPERTY(PropertyInfo(Variant::STRING, #name), "set_" #name, "get_" #name)

	BIND_SYS_STR_PROP(level_up_me_id);
	BIND_SYS_STR_PROP(logo_image_path);
	BIND_SYS_STR_PROP(logo_se_id);
	BIND_SYS_STR_PROP(map_item_use_se_id);
	BIND_SYS_STR_PROP(map_skill_use_se_id);
	BIND_SYS_STR_PROP(battle_start_se_id);
	BIND_SYS_STR_PROP(escape_se_id);
	BIND_SYS_STR_PROP(level_up_se_id);
	BIND_SYS_STR_PROP(action_se_id);
	BIND_SYS_STR_PROP(enemy_damage_se_id);
	BIND_SYS_STR_PROP(ally_damage_se_id);
	BIND_SYS_STR_PROP(enemy_critical_se_id);
	BIND_SYS_STR_PROP(ally_critical_se_id);
	BIND_SYS_STR_PROP(heal_se_id);
	BIND_SYS_STR_PROP(skill_miss_se_id);
	BIND_SYS_STR_PROP(skill_guard_se_id);
	BIND_SYS_STR_PROP(physical_reflect_se_id);
	BIND_SYS_STR_PROP(magic_reflect_se_id);
	BIND_SYS_STR_PROP(other_reflect_se_id);
	BIND_SYS_STR_PROP(element_super_weak_se_id);
	BIND_SYS_STR_PROP(element_weak_se_id);
	BIND_SYS_STR_PROP(element_resist_se_id);
	BIND_SYS_STR_PROP(element_super_resist_se_id);
	BIND_SYS_STR_PROP(element_null_se_id);
	BIND_SYS_STR_PROP(element_absorb_se_id);
	BIND_SYS_STR_PROP(enemy_ko_se_id);
	BIND_SYS_STR_PROP(ally_ko_se_id);
	BIND_SYS_STR_PROP(boss_defeat_flash_se_id);
	BIND_SYS_STR_PROP(boss_defeat_collapse_start_se_id);
	BIND_SYS_STR_PROP(boss_defeat_collapse_loop_se_id);
#undef BIND_SYS_STR_PROP

	ADD_GROUP("Window / UI", "");

	ClassDB::bind_method(D_METHOD("set_window_skin_path", "path"), &GameSystemDatabase::set_window_skin_path);
	ClassDB::bind_method(D_METHOD("get_window_skin_path"), &GameSystemDatabase::get_window_skin_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "window_skin_path"), "set_window_skin_path", "get_window_skin_path");

	ClassDB::bind_method(D_METHOD("set_gameover_image_path", "path"), &GameSystemDatabase::set_gameover_image_path);
	ClassDB::bind_method(D_METHOD("get_gameover_image_path"), &GameSystemDatabase::get_gameover_image_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "gameover_image_path"), "set_gameover_image_path", "get_gameover_image_path");

	ADD_GROUP("Save, Currency & Equipment", "");
	ClassDB::bind_method(D_METHOD("set_save_file_count", "count"), &GameSystemDatabase::set_save_file_count);
	ClassDB::bind_method(D_METHOD("get_save_file_count"), &GameSystemDatabase::get_save_file_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "save_file_count", PROPERTY_HINT_RANGE, "4,100,1"), "set_save_file_count", "get_save_file_count");

	ClassDB::bind_method(D_METHOD("set_currency_unit", "unit"), &GameSystemDatabase::set_currency_unit);
	ClassDB::bind_method(D_METHOD("get_currency_unit"), &GameSystemDatabase::get_currency_unit);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "currency_unit"), "set_currency_unit", "get_currency_unit");

	ClassDB::bind_method(D_METHOD("set_max_gold", "max_gold"), &GameSystemDatabase::set_max_gold);
	ClassDB::bind_method(D_METHOD("get_max_gold"), &GameSystemDatabase::get_max_gold);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "max_gold", PROPERTY_HINT_RANGE, "0,999999999999,1"), "set_max_gold", "get_max_gold");

	ClassDB::bind_method(D_METHOD("set_use_equipment_ep", "enabled"), &GameSystemDatabase::set_use_equipment_ep);
	ClassDB::bind_method(D_METHOD("get_use_equipment_ep"), &GameSystemDatabase::get_use_equipment_ep);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "use_equipment_ep"), "set_use_equipment_ep", "get_use_equipment_ep");

	ADD_GROUP("Battle Rules & Reflection", "");
	ClassDB::bind_method(D_METHOD("set_preemptive_rate_min", "rate"), &GameSystemDatabase::set_preemptive_rate_min);
	ClassDB::bind_method(D_METHOD("get_preemptive_rate_min"), &GameSystemDatabase::get_preemptive_rate_min);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "preemptive_rate_min", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"), "set_preemptive_rate_min", "get_preemptive_rate_min");

	ClassDB::bind_method(D_METHOD("set_preemptive_rate_max", "rate"), &GameSystemDatabase::set_preemptive_rate_max);
	ClassDB::bind_method(D_METHOD("get_preemptive_rate_max"), &GameSystemDatabase::get_preemptive_rate_max);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "preemptive_rate_max", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"), "set_preemptive_rate_max", "get_preemptive_rate_max");

	ClassDB::bind_method(D_METHOD("set_surprise_rate_min", "rate"), &GameSystemDatabase::set_surprise_rate_min);
	ClassDB::bind_method(D_METHOD("get_surprise_rate_min"), &GameSystemDatabase::get_surprise_rate_min);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "surprise_rate_min", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"), "set_surprise_rate_min", "get_surprise_rate_min");

	ClassDB::bind_method(D_METHOD("set_surprise_rate_max", "rate"), &GameSystemDatabase::set_surprise_rate_max);
	ClassDB::bind_method(D_METHOD("get_surprise_rate_max"), &GameSystemDatabase::get_surprise_rate_max);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "surprise_rate_max", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"), "set_surprise_rate_max", "get_surprise_rate_max");

	ClassDB::bind_method(D_METHOD("set_allow_slip_damage_ko", "allow"), &GameSystemDatabase::set_allow_slip_damage_ko);
	ClassDB::bind_method(D_METHOD("get_allow_slip_damage_ko"), &GameSystemDatabase::get_allow_slip_damage_ko);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "allow_slip_damage_ko"), "set_allow_slip_damage_ko", "get_allow_slip_damage_ko");

	ClassDB::bind_method(D_METHOD("set_battle_defeat_condition", "condition"), &GameSystemDatabase::set_battle_defeat_condition);
	ClassDB::bind_method(D_METHOD("get_battle_defeat_condition"), &GameSystemDatabase::get_battle_defeat_condition);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "battle_defeat_condition", PROPERTY_HINT_ENUM, "AllAlliesKO:0,LeaderKO:1"), "set_battle_defeat_condition", "get_battle_defeat_condition");

	ClassDB::bind_method(D_METHOD("set_post_battle_recover_revive", "value"), &GameSystemDatabase::set_post_battle_recover_revive);
	ClassDB::bind_method(D_METHOD("get_post_battle_recover_revive"), &GameSystemDatabase::get_post_battle_recover_revive);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "post_battle_recover_revive"), "set_post_battle_recover_revive", "get_post_battle_recover_revive");

	ClassDB::bind_method(D_METHOD("set_post_battle_recover_hp", "value"), &GameSystemDatabase::set_post_battle_recover_hp);
	ClassDB::bind_method(D_METHOD("get_post_battle_recover_hp"), &GameSystemDatabase::get_post_battle_recover_hp);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "post_battle_recover_hp"), "set_post_battle_recover_hp", "get_post_battle_recover_hp");

	ClassDB::bind_method(D_METHOD("set_post_battle_recover_mp", "value"), &GameSystemDatabase::set_post_battle_recover_mp);
	ClassDB::bind_method(D_METHOD("get_post_battle_recover_mp"), &GameSystemDatabase::get_post_battle_recover_mp);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "post_battle_recover_mp"), "set_post_battle_recover_mp", "get_post_battle_recover_mp");

	ClassDB::bind_method(D_METHOD("set_reflect_multiplier_physical", "value"), &GameSystemDatabase::set_reflect_multiplier_physical);
	ClassDB::bind_method(D_METHOD("get_reflect_multiplier_physical"), &GameSystemDatabase::get_reflect_multiplier_physical);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "reflect_multiplier_physical", PROPERTY_HINT_RANGE, "0.0,100.0,0.01"), "set_reflect_multiplier_physical", "get_reflect_multiplier_physical");

	ClassDB::bind_method(D_METHOD("set_reflect_multiplier_magic", "value"), &GameSystemDatabase::set_reflect_multiplier_magic);
	ClassDB::bind_method(D_METHOD("get_reflect_multiplier_magic"), &GameSystemDatabase::get_reflect_multiplier_magic);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "reflect_multiplier_magic", PROPERTY_HINT_RANGE, "0.0,100.0,0.01"), "set_reflect_multiplier_magic", "get_reflect_multiplier_magic");

	ClassDB::bind_method(D_METHOD("set_reflect_multiplier_other", "value"), &GameSystemDatabase::set_reflect_multiplier_other);
	ClassDB::bind_method(D_METHOD("get_reflect_multiplier_other"), &GameSystemDatabase::get_reflect_multiplier_other);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "reflect_multiplier_other", PROPERTY_HINT_RANGE, "0.0,100.0,0.01"), "set_reflect_multiplier_other", "get_reflect_multiplier_other");

	ClassDB::bind_method(D_METHOD("set_critical_ignore_element_resist", "value"), &GameSystemDatabase::set_critical_ignore_element_resist);
	ClassDB::bind_method(D_METHOD("get_critical_ignore_element_resist"), &GameSystemDatabase::get_critical_ignore_element_resist);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "critical_ignore_element_resist"), "set_critical_ignore_element_resist", "get_critical_ignore_element_resist");

	ClassDB::bind_method(D_METHOD("set_initial_atb", "value"), &GameSystemDatabase::set_initial_atb);
	ClassDB::bind_method(D_METHOD("get_initial_atb"), &GameSystemDatabase::get_initial_atb);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "initial_atb", PROPERTY_HINT_RANGE, "0.0,100.0,0.5"), "set_initial_atb", "get_initial_atb");

	ClassDB::bind_method(D_METHOD("set_agility_atb_variance", "value"), &GameSystemDatabase::set_agility_atb_variance);
	ClassDB::bind_method(D_METHOD("get_agility_atb_variance"), &GameSystemDatabase::get_agility_atb_variance);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "agility_atb_variance", PROPERTY_HINT_RANGE, "0.0,1.0,0.01"), "set_agility_atb_variance", "get_agility_atb_variance");

	ClassDB::bind_method(D_METHOD("set_idle_action_atb_cost_modifier", "value"), &GameSystemDatabase::set_idle_action_atb_cost_modifier);
	ClassDB::bind_method(D_METHOD("get_idle_action_atb_cost_modifier"), &GameSystemDatabase::get_idle_action_atb_cost_modifier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "idle_action_atb_cost_modifier", PROPERTY_HINT_RANGE, "-1.0,10.0,0.01"), "set_idle_action_atb_cost_modifier", "get_idle_action_atb_cost_modifier");

	ADD_GROUP("Custom Stat Visibility", "");
#define BIND_SYS_BOOL(name)                                                                     \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &GameSystemDatabase::set_##name);     \
	ClassDB::bind_method(D_METHOD("get_" #name), &GameSystemDatabase::get_##name);              \
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, #name), "set_" #name, "get_" #name)
	BIND_SYS_BOOL(show_custom_stat_1);
	BIND_SYS_BOOL(show_custom_stat_2);
	BIND_SYS_BOOL(show_custom_stat_3);
	BIND_SYS_BOOL(show_custom_stat_4);
	BIND_SYS_BOOL(show_custom_stat_5);
#undef BIND_SYS_BOOL
	ClassDB::bind_method(D_METHOD("is_custom_stat_shown", "index"), &GameSystemDatabase::is_custom_stat_shown);

	ADD_GROUP("Stat Caps", "");
#define BIND_SYS_CAP(name)                                                                      \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &GameSystemDatabase::set_##name);     \
	ClassDB::bind_method(D_METHOD("get_" #name), &GameSystemDatabase::get_##name);              \
	ADD_PROPERTY(PropertyInfo(Variant::INT, #name, PROPERTY_HINT_RANGE, "0,999999999999,1"), "set_" #name, "get_" #name)
	BIND_SYS_CAP(stat_cap_max_hp);
	BIND_SYS_CAP(stat_cap_max_mp);
	BIND_SYS_CAP(stat_cap_attack);
	BIND_SYS_CAP(stat_cap_defense);
	BIND_SYS_CAP(stat_cap_magic_attack);
	BIND_SYS_CAP(stat_cap_magic_defense);
	BIND_SYS_CAP(stat_cap_agility);
	BIND_SYS_CAP(stat_cap_custom_1);
	BIND_SYS_CAP(stat_cap_custom_2);
	BIND_SYS_CAP(stat_cap_custom_3);
	BIND_SYS_CAP(stat_cap_custom_4);
	BIND_SYS_CAP(stat_cap_custom_5);
#undef BIND_SYS_CAP
	ClassDB::bind_method(D_METHOD("get_stat_cap_for_dependent_stat", "dep_stat"), &GameSystemDatabase::get_stat_cap_for_dependent_stat);

	ADD_GROUP("Summon Limits, Level Diff Rewards & Item Slots", "");
	ClassDB::bind_method(D_METHOD("set_summon_limits", "entries"), &GameSystemDatabase::set_summon_limits);
	ClassDB::bind_method(D_METHOD("get_summon_limits"), &GameSystemDatabase::get_summon_limits);
	const String summon_limit_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":SummonLimitEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "summon_limits", PROPERTY_HINT_ARRAY_TYPE, summon_limit_hint), "set_summon_limits", "get_summon_limits");
	ClassDB::bind_method(D_METHOD("get_summon_limit_for_tag", "tag"), &GameSystemDatabase::get_summon_limit_for_tag);

	ClassDB::bind_method(D_METHOD("set_item_possession_tag_limits", "entries"), &GameSystemDatabase::set_item_possession_tag_limits);
	ClassDB::bind_method(D_METHOD("get_item_possession_tag_limits"), &GameSystemDatabase::get_item_possession_tag_limits);
	const String item_tag_limit_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ItemPossessionTagLimitEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "item_possession_tag_limits", PROPERTY_HINT_ARRAY_TYPE, item_tag_limit_hint), "set_item_possession_tag_limits", "get_item_possession_tag_limits");
	ClassDB::bind_method(D_METHOD("get_item_possession_tag_limit", "tag"), &GameSystemDatabase::get_item_possession_tag_limit);

	const String shop_currency_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ShopCurrencyEntry";
	ClassDB::bind_method(D_METHOD("set_variable_currencies", "entries"), &GameSystemDatabase::set_variable_currencies);
	ClassDB::bind_method(D_METHOD("get_variable_currencies"), &GameSystemDatabase::get_variable_currencies);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "variable_currencies", PROPERTY_HINT_ARRAY_TYPE, shop_currency_hint), "set_variable_currencies", "get_variable_currencies");
	ClassDB::bind_method(D_METHOD("get_variable_currency", "index"), &GameSystemDatabase::get_variable_currency);

	ClassDB::bind_method(D_METHOD("set_item_currencies", "entries"), &GameSystemDatabase::set_item_currencies);
	ClassDB::bind_method(D_METHOD("get_item_currencies"), &GameSystemDatabase::get_item_currencies);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "item_currencies", PROPERTY_HINT_ARRAY_TYPE, shop_currency_hint), "set_item_currencies", "get_item_currencies");
	ClassDB::bind_method(D_METHOD("get_item_currency", "index"), &GameSystemDatabase::get_item_currency);

	ClassDB::bind_method(D_METHOD("set_enable_exp_level_diff_correction", "enabled"), &GameSystemDatabase::set_enable_exp_level_diff_correction);
	ClassDB::bind_method(D_METHOD("get_enable_exp_level_diff_correction"), &GameSystemDatabase::get_enable_exp_level_diff_correction);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "enable_exp_level_diff_correction"), "set_enable_exp_level_diff_correction", "get_enable_exp_level_diff_correction");

	ClassDB::bind_method(D_METHOD("set_enable_gold_level_diff_correction", "enabled"), &GameSystemDatabase::set_enable_gold_level_diff_correction);
	ClassDB::bind_method(D_METHOD("get_enable_gold_level_diff_correction"), &GameSystemDatabase::get_enable_gold_level_diff_correction);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "enable_gold_level_diff_correction"), "set_enable_gold_level_diff_correction", "get_enable_gold_level_diff_correction");

	ClassDB::bind_method(D_METHOD("set_use_item_slots", "enabled"), &GameSystemDatabase::set_use_item_slots);
	ClassDB::bind_method(D_METHOD("get_use_item_slots"), &GameSystemDatabase::get_use_item_slots);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "use_item_slots"), "set_use_item_slots", "get_use_item_slots");

	ClassDB::bind_method(D_METHOD("set_show_menu_teleport_command", "enabled"), &GameSystemDatabase::set_show_menu_teleport_command);
	ClassDB::bind_method(D_METHOD("get_show_menu_teleport_command"), &GameSystemDatabase::get_show_menu_teleport_command);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "show_menu_teleport_command"), "set_show_menu_teleport_command", "get_show_menu_teleport_command");

	ClassDB::bind_method(D_METHOD("set_show_menu_formation_command", "enabled"), &GameSystemDatabase::set_show_menu_formation_command);
	ClassDB::bind_method(D_METHOD("get_show_menu_formation_command"), &GameSystemDatabase::get_show_menu_formation_command);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "show_menu_formation_command"), "set_show_menu_formation_command", "get_show_menu_formation_command");

	ClassDB::bind_method(D_METHOD("set_encyclopedia_show_completion_rate", "enabled"), &GameSystemDatabase::set_encyclopedia_show_completion_rate);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_show_completion_rate"), &GameSystemDatabase::get_encyclopedia_show_completion_rate);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "encyclopedia_show_completion_rate"), "set_encyclopedia_show_completion_rate", "get_encyclopedia_show_completion_rate");

	ClassDB::bind_method(D_METHOD("set_encyclopedia_register_on_enemy_defeat", "enabled"), &GameSystemDatabase::set_encyclopedia_register_on_enemy_defeat);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_register_on_enemy_defeat"), &GameSystemDatabase::get_encyclopedia_register_on_enemy_defeat);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "encyclopedia_register_on_enemy_defeat"), "set_encyclopedia_register_on_enemy_defeat", "get_encyclopedia_register_on_enemy_defeat");

	ClassDB::bind_method(D_METHOD("set_encyclopedia_enemy_order", "ids"), &GameSystemDatabase::set_encyclopedia_enemy_order);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_enemy_order"), &GameSystemDatabase::get_encyclopedia_enemy_order);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "encyclopedia_enemy_order"), "set_encyclopedia_enemy_order", "get_encyclopedia_enemy_order");

	ClassDB::bind_method(D_METHOD("set_encyclopedia_item_order", "entries"), &GameSystemDatabase::set_encyclopedia_item_order);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_item_order"), &GameSystemDatabase::get_encyclopedia_item_order);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "encyclopedia_item_order"), "set_encyclopedia_item_order", "get_encyclopedia_item_order");

	ClassDB::bind_method(D_METHOD("set_show_menu_enemy_encyclopedia_command", "enabled"), &GameSystemDatabase::set_show_menu_enemy_encyclopedia_command);
	ClassDB::bind_method(D_METHOD("get_show_menu_enemy_encyclopedia_command"), &GameSystemDatabase::get_show_menu_enemy_encyclopedia_command);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "show_menu_enemy_encyclopedia_command"), "set_show_menu_enemy_encyclopedia_command", "get_show_menu_enemy_encyclopedia_command");

	ClassDB::bind_method(D_METHOD("set_show_menu_item_encyclopedia_command", "enabled"), &GameSystemDatabase::set_show_menu_item_encyclopedia_command);
	ClassDB::bind_method(D_METHOD("get_show_menu_item_encyclopedia_command"), &GameSystemDatabase::get_show_menu_item_encyclopedia_command);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "show_menu_item_encyclopedia_command"), "set_show_menu_item_encyclopedia_command", "get_show_menu_item_encyclopedia_command");

	ClassDB::bind_method(D_METHOD("set_show_battle_auto_command", "enabled"), &GameSystemDatabase::set_show_battle_auto_command);
	ClassDB::bind_method(D_METHOD("get_show_battle_auto_command"), &GameSystemDatabase::get_show_battle_auto_command);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "show_battle_auto_command"), "set_show_battle_auto_command", "get_show_battle_auto_command");

	ADD_GROUP("Name Input", "");
	ClassDB::bind_method(D_METHOD("set_name_input_unique_ally_ids", "ids"), &GameSystemDatabase::set_name_input_unique_ally_ids);
	ClassDB::bind_method(D_METHOD("get_name_input_unique_ally_ids"), &GameSystemDatabase::get_name_input_unique_ally_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "name_input_unique_ally_ids"), "set_name_input_unique_ally_ids", "get_name_input_unique_ally_ids");

	ClassDB::bind_method(D_METHOD("set_name_input_ng_words", "words"), &GameSystemDatabase::set_name_input_ng_words);
	ClassDB::bind_method(D_METHOD("get_name_input_ng_words"), &GameSystemDatabase::get_name_input_ng_words);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "name_input_ng_words"), "set_name_input_ng_words", "get_name_input_ng_words");

	ADD_GROUP("Mastery & Skill Slots", "");
	ClassDB::bind_method(D_METHOD("set_show_menu_mastery_command", "enabled"), &GameSystemDatabase::set_show_menu_mastery_command);
	ClassDB::bind_method(D_METHOD("get_show_menu_mastery_command"), &GameSystemDatabase::get_show_menu_mastery_command);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "show_menu_mastery_command"), "set_show_menu_mastery_command", "get_show_menu_mastery_command");

	ClassDB::bind_method(D_METHOD("set_use_skill_slots", "enabled"), &GameSystemDatabase::set_use_skill_slots);
	ClassDB::bind_method(D_METHOD("get_use_skill_slots"), &GameSystemDatabase::get_use_skill_slots);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "use_skill_slots"), "set_use_skill_slots", "get_use_skill_slots");

	ClassDB::bind_method(D_METHOD("set_use_skill_slot_cp", "enabled"), &GameSystemDatabase::set_use_skill_slot_cp);
	ClassDB::bind_method(D_METHOD("get_use_skill_slot_cp"), &GameSystemDatabase::get_use_skill_slot_cp);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "use_skill_slot_cp"), "set_use_skill_slot_cp", "get_use_skill_slot_cp");

	ADD_GROUP("Job System", "");
	ClassDB::bind_method(D_METHOD("set_show_menu_job_command", "enabled"), &GameSystemDatabase::set_show_menu_job_command);
	ClassDB::bind_method(D_METHOD("get_show_menu_job_command"), &GameSystemDatabase::get_show_menu_job_command);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "show_menu_job_command"), "set_show_menu_job_command", "get_show_menu_job_command");

	ClassDB::bind_method(D_METHOD("set_job_system_mode", "mode"), &GameSystemDatabase::set_job_system_mode);
	ClassDB::bind_method(D_METHOD("get_job_system_mode"), &GameSystemDatabase::get_job_system_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "job_system_mode", PROPERTY_HINT_ENUM, "None:0,SyncActorLevel:1,JobPoint:2,JobExp:3,JobPointMulti:4"), "set_job_system_mode", "get_job_system_mode");

	ClassDB::bind_method(D_METHOD("set_job_point_max_allocated_jobs", "max_jobs"), &GameSystemDatabase::set_job_point_max_allocated_jobs);
	ClassDB::bind_method(D_METHOD("get_job_point_max_allocated_jobs"), &GameSystemDatabase::get_job_point_max_allocated_jobs);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "job_point_max_allocated_jobs", PROPERTY_HINT_RANGE, "0,999,1"), "set_job_point_max_allocated_jobs", "get_job_point_max_allocated_jobs");

	const String job_tag_lim_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JobTagAllocationLimitEntry";
	ClassDB::bind_method(D_METHOD("set_job_tag_allocation_limits", "entries"), &GameSystemDatabase::set_job_tag_allocation_limits);
	ClassDB::bind_method(D_METHOD("get_job_tag_allocation_limits"), &GameSystemDatabase::get_job_tag_allocation_limits);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "job_tag_allocation_limits", PROPERTY_HINT_ARRAY_TYPE, job_tag_lim_hint), "set_job_tag_allocation_limits", "get_job_tag_allocation_limits");
	ClassDB::bind_method(D_METHOD("get_job_tag_allocation_limit", "tag"), &GameSystemDatabase::get_job_tag_allocation_limit);

	ClassDB::bind_method(D_METHOD("set_job_point_tag_filters", "tags"), &GameSystemDatabase::set_job_point_tag_filters);
	ClassDB::bind_method(D_METHOD("get_job_point_tag_filters"), &GameSystemDatabase::get_job_point_tag_filters);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "job_point_tag_filters"), "set_job_point_tag_filters", "get_job_point_tag_filters");

	ClassDB::bind_method(D_METHOD("set_forged_equipment_limit", "limit"), &GameSystemDatabase::set_forged_equipment_limit);
	ClassDB::bind_method(D_METHOD("get_forged_equipment_limit"), &GameSystemDatabase::get_forged_equipment_limit);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "forged_equipment_limit", PROPERTY_HINT_RANGE, "100,500,1"), "set_forged_equipment_limit", "get_forged_equipment_limit");

	ClassDB::bind_method(D_METHOD("set_reset_gold_on_new_game_plus", "reset"), &GameSystemDatabase::set_reset_gold_on_new_game_plus);
	ClassDB::bind_method(D_METHOD("get_reset_gold_on_new_game_plus"), &GameSystemDatabase::get_reset_gold_on_new_game_plus);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "reset_gold_on_new_game_plus"), "set_reset_gold_on_new_game_plus", "get_reset_gold_on_new_game_plus");

	ClassDB::bind_method(D_METHOD("set_ng_plus_count_int_var_key", "key"), &GameSystemDatabase::set_ng_plus_count_int_var_key);
	ClassDB::bind_method(D_METHOD("get_ng_plus_count_int_var_key"), &GameSystemDatabase::get_ng_plus_count_int_var_key);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "ng_plus_count_int_var_key"), "set_ng_plus_count_int_var_key", "get_ng_plus_count_int_var_key");

	ADD_GROUP("Damage Formula & Scripts", "");
	ClassDB::bind_method(D_METHOD("set_attack_power_multiplier", "value"), &GameSystemDatabase::set_attack_power_multiplier);
	ClassDB::bind_method(D_METHOD("get_attack_power_multiplier"), &GameSystemDatabase::get_attack_power_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "attack_power_multiplier", PROPERTY_HINT_RANGE, "0.5,4.0,0.01"), "set_attack_power_multiplier", "get_attack_power_multiplier");

	ClassDB::bind_method(D_METHOD("set_defense_power_multiplier", "value"), &GameSystemDatabase::set_defense_power_multiplier);
	ClassDB::bind_method(D_METHOD("get_defense_power_multiplier"), &GameSystemDatabase::get_defense_power_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "defense_power_multiplier", PROPERTY_HINT_RANGE, "0.25,4.0,0.01"), "set_defense_power_multiplier", "get_defense_power_multiplier");

	ClassDB::bind_method(D_METHOD("set_critical_power_multiplier", "value"), &GameSystemDatabase::set_critical_power_multiplier);
	ClassDB::bind_method(D_METHOD("get_critical_power_multiplier"), &GameSystemDatabase::get_critical_power_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "critical_power_multiplier", PROPERTY_HINT_RANGE, "1.0,6.0,0.01"), "set_critical_power_multiplier", "get_critical_power_multiplier");

	ClassDB::bind_method(D_METHOD("set_critical_defense_multiplier", "value"), &GameSystemDatabase::set_critical_defense_multiplier);
	ClassDB::bind_method(D_METHOD("get_critical_defense_multiplier"), &GameSystemDatabase::get_critical_defense_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "critical_defense_multiplier", PROPERTY_HINT_RANGE, "0.0,1.0,0.01"), "set_critical_defense_multiplier", "get_critical_defense_multiplier");

	ClassDB::bind_method(D_METHOD("set_dual_wield_power_multiplier", "value"), &GameSystemDatabase::set_dual_wield_power_multiplier);
	ClassDB::bind_method(D_METHOD("get_dual_wield_power_multiplier"), &GameSystemDatabase::get_dual_wield_power_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "dual_wield_power_multiplier", PROPERTY_HINT_RANGE, "0.0,1.0,0.01"), "set_dual_wield_power_multiplier", "get_dual_wield_power_multiplier");

	ClassDB::bind_method(D_METHOD("set_hit_rate_script", "script"), &GameSystemDatabase::set_hit_rate_script);
	ClassDB::bind_method(D_METHOD("get_hit_rate_script"), &GameSystemDatabase::get_hit_rate_script);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "hit_rate_script"), "set_hit_rate_script", "get_hit_rate_script");

	ClassDB::bind_method(D_METHOD("set_critical_rate_script", "script"), &GameSystemDatabase::set_critical_rate_script);
	ClassDB::bind_method(D_METHOD("get_critical_rate_script"), &GameSystemDatabase::get_critical_rate_script);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "critical_rate_script"), "set_critical_rate_script", "get_critical_rate_script");

	ClassDB::bind_method(D_METHOD("set_status_inflict_rate_script", "script"), &GameSystemDatabase::set_status_inflict_rate_script);
	ClassDB::bind_method(D_METHOD("get_status_inflict_rate_script"), &GameSystemDatabase::get_status_inflict_rate_script);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "status_inflict_rate_script"), "set_status_inflict_rate_script", "get_status_inflict_rate_script");

	ClassDB::bind_method(D_METHOD("set_status_duration_script", "script"), &GameSystemDatabase::set_status_duration_script);
	ClassDB::bind_method(D_METHOD("get_status_duration_script"), &GameSystemDatabase::get_status_duration_script);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "status_duration_script"), "set_status_duration_script", "get_status_duration_script");

	ADD_GROUP("Back Row & Party Formations", "");
	ClassDB::bind_method(D_METHOD("set_back_row_stat_changes", "profile"), &GameSystemDatabase::set_back_row_stat_changes);
	ClassDB::bind_method(D_METHOD("get_back_row_stat_changes"), &GameSystemDatabase::get_back_row_stat_changes);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "back_row_stat_changes", PROPERTY_HINT_RESOURCE_TYPE, "StatModifierProfile"),
			"set_back_row_stat_changes",
			"get_back_row_stat_changes");

	ClassDB::bind_method(D_METHOD("set_party_formation_rows", "rows"), &GameSystemDatabase::set_party_formation_rows);
	ClassDB::bind_method(D_METHOD("get_party_formation_rows"), &GameSystemDatabase::get_party_formation_rows);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_INT32_ARRAY, "party_formation_rows"), "set_party_formation_rows", "get_party_formation_rows");

	ClassDB::bind_method(D_METHOD("set_party_formation_cols", "cols"), &GameSystemDatabase::set_party_formation_cols);
	ClassDB::bind_method(D_METHOD("get_party_formation_cols"), &GameSystemDatabase::get_party_formation_cols);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_INT32_ARRAY, "party_formation_cols"), "set_party_formation_cols", "get_party_formation_cols");

	ClassDB::bind_method(D_METHOD("get_party_member_row", "party_size", "member_index"), &GameSystemDatabase::get_party_member_row);
	ClassDB::bind_method(D_METHOD("get_party_member_col", "party_size", "member_index"), &GameSystemDatabase::get_party_member_col);
	ClassDB::bind_method(D_METHOD("set_party_member_row", "party_size", "member_index", "row"), &GameSystemDatabase::set_party_member_row);
	ClassDB::bind_method(D_METHOD("set_party_member_col", "party_size", "member_index", "col"), &GameSystemDatabase::set_party_member_col);
	ClassDB::bind_method(D_METHOD("reset_party_formations_to_default"), &GameSystemDatabase::reset_party_formations_to_default);
	ClassDB::bind_static_method("GameSystemDatabase", D_METHOD("get_default_formation_row", "party_size", "member_index"), &GameSystemDatabase::get_default_formation_row);
	ClassDB::bind_static_method("GameSystemDatabase", D_METHOD("get_default_formation_col", "party_size", "member_index"), &GameSystemDatabase::get_default_formation_col);

	ADD_GROUP("Battle Start Transition", "");
	ClassDB::bind_method(D_METHOD("set_battle_start_transition_type", "transition_type"), &GameSystemDatabase::set_battle_start_transition_type);
	ClassDB::bind_method(D_METHOD("get_battle_start_transition_type"), &GameSystemDatabase::get_battle_start_transition_type);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "battle_start_transition_type", PROPERTY_HINT_RANGE, "0,24,1"), "set_battle_start_transition_type", "get_battle_start_transition_type");

	ClassDB::bind_method(D_METHOD("set_battle_start_fade_color_r", "r"), &GameSystemDatabase::set_battle_start_fade_color_r);
	ClassDB::bind_method(D_METHOD("get_battle_start_fade_color_r"), &GameSystemDatabase::get_battle_start_fade_color_r);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "battle_start_fade_color_r", PROPERTY_HINT_RANGE, "0,255,1"), "set_battle_start_fade_color_r", "get_battle_start_fade_color_r");

	ClassDB::bind_method(D_METHOD("set_battle_start_fade_color_g", "g"), &GameSystemDatabase::set_battle_start_fade_color_g);
	ClassDB::bind_method(D_METHOD("get_battle_start_fade_color_g"), &GameSystemDatabase::get_battle_start_fade_color_g);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "battle_start_fade_color_g", PROPERTY_HINT_RANGE, "0,255,1"), "set_battle_start_fade_color_g", "get_battle_start_fade_color_g");

	ClassDB::bind_method(D_METHOD("set_battle_start_fade_color_b", "b"), &GameSystemDatabase::set_battle_start_fade_color_b);
	ClassDB::bind_method(D_METHOD("get_battle_start_fade_color_b"), &GameSystemDatabase::get_battle_start_fade_color_b);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "battle_start_fade_color_b", PROPERTY_HINT_RANGE, "0,255,1"), "set_battle_start_fade_color_b", "get_battle_start_fade_color_b");

	ClassDB::bind_static_method("GameSystemDatabase", D_METHOD("calculate_level_diff_coeff", "enemy_level", "party_avg_level"), &GameSystemDatabase::calculate_level_diff_coeff);
	ClassDB::bind_static_method("GameSystemDatabase", D_METHOD("apply_level_diff_reward_correction", "base_amount", "enemy_level", "party_avg_level"), &GameSystemDatabase::apply_level_diff_reward_correction);

	BIND_CONSTANT(MIN_PARTY_MEMBERS);
	BIND_CONSTANT(MAX_PARTY_MEMBERS_LIMIT);
	BIND_CONSTANT(BATTLE_DEFEAT_ALL_KO);
	BIND_CONSTANT(BATTLE_DEFEAT_LEADER_KO);
}

void GameSystemDatabase::set_game_name(const godot::String &p_name) {
	game_name = p_name;
}

godot::String GameSystemDatabase::get_game_name() const {
	return game_name;
}

void GameSystemDatabase::set_game_version_major(int32_t p_v) {
	game_version_major = std::clamp(p_v, 0, 999999);
}

int32_t GameSystemDatabase::get_game_version_major() const {
	return game_version_major;
}

void GameSystemDatabase::set_game_version_minor(int32_t p_v) {
	game_version_minor = std::clamp(p_v, 0, 999999);
}

int32_t GameSystemDatabase::get_game_version_minor() const {
	return game_version_minor;
}

void GameSystemDatabase::set_game_version_sub(int32_t p_v) {
	game_version_sub = std::clamp(p_v, 0, 999999);
}

int32_t GameSystemDatabase::get_game_version_sub() const {
	return game_version_sub;
}

void GameSystemDatabase::set_game_version_prefix(const godot::String &p_prefix) {
	game_version_prefix = p_prefix;
}

godot::String GameSystemDatabase::get_game_version_prefix() const {
	return game_version_prefix;
}

void GameSystemDatabase::set_game_version_suffix(const godot::String &p_suffix) {
	game_version_suffix = p_suffix;
}

godot::String GameSystemDatabase::get_game_version_suffix() const {
	return game_version_suffix;
}

void GameSystemDatabase::set_game_version_id(int32_t p_id) {
	game_version_id = std::max(0, p_id);
}

int32_t GameSystemDatabase::get_game_version_id() const {
	return game_version_id;
}

godot::String GameSystemDatabase::format_game_version_string() const {
	const godot::String dot(".");
	godot::String out;
	const godot::String pre = game_version_prefix.strip_edges();
	if (!pre.is_empty()) {
		out += pre + dot;
	}
	out += godot::String::num_int64(game_version_major)
			+ dot + godot::String::num_int64(game_version_minor)
			+ dot + godot::String::num_int64(game_version_sub);
	const godot::String suf = game_version_suffix.strip_edges();
	if (!suf.is_empty()) {
		out += dot + suf;
	}
	return out;
}

void GameSystemDatabase::set_battle_mode(int32_t p_mode) {
	battle_mode = (p_mode == BATTLE_MODE_ATB) ? BATTLE_MODE_ATB : BATTLE_MODE_TURN_BASED;
}

int32_t GameSystemDatabase::get_battle_mode() const {
	return battle_mode;
}

void GameSystemDatabase::set_atb_speed_scale(double p_scale) {
	atb_speed_scale = std::max(0.1, p_scale);
}

double GameSystemDatabase::get_atb_speed_scale() const {
	return atb_speed_scale;
}

void GameSystemDatabase::set_atb_wait_during_input(bool p_wait) {
	atb_wait_during_input = p_wait;
}

bool GameSystemDatabase::get_atb_wait_during_input() const {
	return atb_wait_during_input;
}

void GameSystemDatabase::set_guard_damage_reduction_rate(double p_rate) {
	guard_damage_reduction_rate = std::clamp(p_rate, 0.0, 1.0);
}

double GameSystemDatabase::get_guard_damage_reduction_rate() const {
	return guard_damage_reduction_rate;
}

void GameSystemDatabase::set_keep_learned_skills_after_battle(bool p_keep) {
	keep_learned_skills_after_battle = p_keep;
}

bool GameSystemDatabase::get_keep_learned_skills_after_battle() const {
	return keep_learned_skills_after_battle;
}

void GameSystemDatabase::set_preemptive_strike_enabled(bool p_enabled) {
	preemptive_strike_enabled = p_enabled;
}

bool GameSystemDatabase::get_preemptive_strike_enabled() const {
	return preemptive_strike_enabled;
}

void GameSystemDatabase::set_disable_escape_on_surprise(bool p_enabled) {
	disable_escape_on_surprise = p_enabled;
}

bool GameSystemDatabase::get_disable_escape_on_surprise() const {
	return disable_escape_on_surprise;
}

void GameSystemDatabase::set_base_preemptive_rate(double p_rate) {
	base_preemptive_rate = std::clamp(p_rate, 0.0, 1.0);
}

double GameSystemDatabase::get_base_preemptive_rate() const {
	return base_preemptive_rate;
}

void GameSystemDatabase::set_base_surprise_rate(double p_rate) {
	base_surprise_rate = std::clamp(p_rate, 0.0, 1.0);
}

double GameSystemDatabase::get_base_surprise_rate() const {
	return base_surprise_rate;
}

void GameSystemDatabase::set_ko_member_exp_rate(double p_rate) {
	ko_member_exp_rate = std::clamp(p_rate, 0.0, 10.0);
}

double GameSystemDatabase::get_ko_member_exp_rate() const {
	return ko_member_exp_rate;
}

void GameSystemDatabase::set_reserve_member_exp_rate(double p_rate) {
	reserve_member_exp_rate = std::clamp(p_rate, 0.0, 10.0);
}

double GameSystemDatabase::get_reserve_member_exp_rate() const {
	return reserve_member_exp_rate;
}

void GameSystemDatabase::set_max_party_members(int32_t p_count) {
	max_party_members = std::clamp(p_count, MIN_PARTY_MEMBERS, MAX_PARTY_MEMBERS_LIMIT);
}

int32_t GameSystemDatabase::get_max_party_members() const {
	return max_party_members;
}

void GameSystemDatabase::set_max_possession_count(int32_t p_count) {
	max_possession_count = std::clamp(p_count, 1, 999999);
}

int32_t GameSystemDatabase::get_max_possession_count() const {
	return max_possession_count;
}

void GameSystemDatabase::set_item_possession_tag_limits(const godot::TypedArray<ItemPossessionTagLimitEntry> &p_entries) {
	item_possession_tag_limits = p_entries;
}

godot::TypedArray<ItemPossessionTagLimitEntry> GameSystemDatabase::get_item_possession_tag_limits() const {
	return item_possession_tag_limits;
}

int32_t GameSystemDatabase::get_item_possession_tag_limit(const godot::String &p_tag) const {
	const godot::String target_tag = p_tag.strip_edges();
	if (target_tag.is_empty()) {
		return 0;
	}
	for (int64_t i = 0; i < item_possession_tag_limits.size(); ++i) {
		const godot::Ref<ItemPossessionTagLimitEntry> entry = item_possession_tag_limits[i];
		if (!entry.is_valid()) {
			continue;
		}
		if (entry->get_tag_name().strip_edges() == target_tag) {
			return std::max(0, entry->get_max_count());
		}
	}
	return 0;
}

void GameSystemDatabase::set_variable_currencies(const godot::TypedArray<ShopCurrencyEntry> &p_entries) {
	godot::TypedArray<ShopCurrencyEntry> clamped;
	const int64_t count = std::min<int64_t>(p_entries.size(), 3);
	for (int64_t i = 0; i < count; ++i) {
		clamped.push_back(p_entries[i]);
	}
	variable_currencies = clamped;
}

godot::TypedArray<ShopCurrencyEntry> GameSystemDatabase::get_variable_currencies() const {
	return variable_currencies;
}

godot::Ref<ShopCurrencyEntry> GameSystemDatabase::get_variable_currency(int32_t p_index) const {
	if (p_index < 0 || p_index >= 3 || p_index >= variable_currencies.size()) {
		return godot::Ref<ShopCurrencyEntry>();
	}
	return godot::Ref<ShopCurrencyEntry>(variable_currencies[p_index]);
}

void GameSystemDatabase::set_item_currencies(const godot::TypedArray<ShopCurrencyEntry> &p_entries) {
	godot::TypedArray<ShopCurrencyEntry> clamped;
	const int64_t count = std::min<int64_t>(p_entries.size(), 3);
	for (int64_t i = 0; i < count; ++i) {
		clamped.push_back(p_entries[i]);
	}
	item_currencies = clamped;
}

godot::TypedArray<ShopCurrencyEntry> GameSystemDatabase::get_item_currencies() const {
	return item_currencies;
}

godot::Ref<ShopCurrencyEntry> GameSystemDatabase::get_item_currency(int32_t p_index) const {
	if (p_index < 0 || p_index >= 3 || p_index >= item_currencies.size()) {
		return godot::Ref<ShopCurrencyEntry>();
	}
	return godot::Ref<ShopCurrencyEntry>(item_currencies[p_index]);
}

void GameSystemDatabase::set_game_start_event_commands(const godot::Array &p_commands) {
	game_start_event_commands = p_commands;
}

godot::Array GameSystemDatabase::get_game_start_event_commands() const {
	return game_start_event_commands;
}

void GameSystemDatabase::set_start_map_id(const godot::String &p_id) {
	start_map_id = p_id;
}

godot::String GameSystemDatabase::get_start_map_id() const {
	return start_map_id;
}

void GameSystemDatabase::set_start_pos_x(int32_t p_x) {
	start_pos_x = p_x < 0 ? -1 : p_x;
}

int32_t GameSystemDatabase::get_start_pos_x() const {
	return start_pos_x;
}

void GameSystemDatabase::set_start_pos_y(int32_t p_y) {
	start_pos_y = p_y < 0 ? -1 : p_y;
}

int32_t GameSystemDatabase::get_start_pos_y() const {
	return start_pos_y;
}

void GameSystemDatabase::set_title_bgm_id(const godot::String &p_id) {
	title_bgm_id = p_id;
}

godot::String GameSystemDatabase::get_title_bgm_id() const {
	return title_bgm_id;
}

void GameSystemDatabase::set_battle_bgm_id(const godot::String &p_id) {
	battle_bgm_id = p_id;
}

godot::String GameSystemDatabase::get_battle_bgm_id() const {
	return battle_bgm_id;
}

void GameSystemDatabase::set_victory_me_id(const godot::String &p_id) {
	victory_me_id = p_id;
}

godot::String GameSystemDatabase::get_victory_me_id() const {
	return victory_me_id;
}

void GameSystemDatabase::set_victory_bgm_id(const godot::String &p_id) {
	victory_bgm_id = p_id;
}

godot::String GameSystemDatabase::get_victory_bgm_id() const {
	return victory_bgm_id;
}

void GameSystemDatabase::set_gameover_me_id(const godot::String &p_id) {
	gameover_me_id = p_id;
}

godot::String GameSystemDatabase::get_gameover_me_id() const {
	return gameover_me_id;
}

void GameSystemDatabase::set_gameover_bgm_id(const godot::String &p_id) {
	gameover_bgm_id = p_id;
}

godot::String GameSystemDatabase::get_gameover_bgm_id() const {
	return gameover_bgm_id;
}

void GameSystemDatabase::set_cursor_se_id(const godot::String &p_id) {
	cursor_se_id = p_id;
}

godot::String GameSystemDatabase::get_cursor_se_id() const {
	return cursor_se_id;
}

void GameSystemDatabase::set_ok_se_id(const godot::String &p_id) {
	ok_se_id = p_id;
}

godot::String GameSystemDatabase::get_ok_se_id() const {
	return ok_se_id;
}

void GameSystemDatabase::set_cancel_se_id(const godot::String &p_id) {
	cancel_se_id = p_id;
}

godot::String GameSystemDatabase::get_cancel_se_id() const {
	return cancel_se_id;
}

void GameSystemDatabase::set_buzzer_se_id(const godot::String &p_id) {
	buzzer_se_id = p_id;
}

godot::String GameSystemDatabase::get_buzzer_se_id() const {
	return buzzer_se_id;
}

void GameSystemDatabase::set_save_se_id(const godot::String &p_id) {
	save_se_id = p_id;
}

godot::String GameSystemDatabase::get_save_se_id() const {
	return save_se_id;
}

void GameSystemDatabase::set_load_se_id(const godot::String &p_id) {
	load_se_id = p_id;
}

godot::String GameSystemDatabase::get_load_se_id() const {
	return load_se_id;
}

void GameSystemDatabase::set_save_delete_se_id(const godot::String &p_id) {
	save_delete_se_id = p_id;
}

godot::String GameSystemDatabase::get_save_delete_se_id() const {
	return save_delete_se_id;
}

void GameSystemDatabase::set_equip_se_id(const godot::String &p_id) {
	equip_se_id = p_id;
}

godot::String GameSystemDatabase::get_equip_se_id() const {
	return equip_se_id;
}

void GameSystemDatabase::set_shop_se_id(const godot::String &p_id) {
	shop_se_id = p_id;
}

godot::String GameSystemDatabase::get_shop_se_id() const {
	return shop_se_id;
}

#define IMPL_SYS_STR_PROP(name)                                                                  \
	void GameSystemDatabase::set_##name(const godot::String &p_val) { name = p_val.strip_edges(); } \
	godot::String GameSystemDatabase::get_##name() const { return name; }

IMPL_SYS_STR_PROP(level_up_me_id)
IMPL_SYS_STR_PROP(logo_image_path)
IMPL_SYS_STR_PROP(logo_se_id)
IMPL_SYS_STR_PROP(map_item_use_se_id)
IMPL_SYS_STR_PROP(map_skill_use_se_id)
IMPL_SYS_STR_PROP(battle_start_se_id)
IMPL_SYS_STR_PROP(escape_se_id)
IMPL_SYS_STR_PROP(level_up_se_id)
IMPL_SYS_STR_PROP(action_se_id)
IMPL_SYS_STR_PROP(enemy_damage_se_id)
IMPL_SYS_STR_PROP(ally_damage_se_id)
IMPL_SYS_STR_PROP(enemy_critical_se_id)
IMPL_SYS_STR_PROP(ally_critical_se_id)
IMPL_SYS_STR_PROP(heal_se_id)
IMPL_SYS_STR_PROP(skill_miss_se_id)
IMPL_SYS_STR_PROP(skill_guard_se_id)
IMPL_SYS_STR_PROP(physical_reflect_se_id)
IMPL_SYS_STR_PROP(magic_reflect_se_id)
IMPL_SYS_STR_PROP(other_reflect_se_id)
IMPL_SYS_STR_PROP(element_super_weak_se_id)
IMPL_SYS_STR_PROP(element_weak_se_id)
IMPL_SYS_STR_PROP(element_resist_se_id)
IMPL_SYS_STR_PROP(element_super_resist_se_id)
IMPL_SYS_STR_PROP(element_null_se_id)
IMPL_SYS_STR_PROP(element_absorb_se_id)
IMPL_SYS_STR_PROP(enemy_ko_se_id)
IMPL_SYS_STR_PROP(ally_ko_se_id)
IMPL_SYS_STR_PROP(boss_defeat_flash_se_id)
IMPL_SYS_STR_PROP(boss_defeat_collapse_start_se_id)
IMPL_SYS_STR_PROP(boss_defeat_collapse_loop_se_id)
#undef IMPL_SYS_STR_PROP

void GameSystemDatabase::set_window_skin_path(const godot::String &p_path) {
	window_skin_path = p_path;
}

godot::String GameSystemDatabase::get_window_skin_path() const {
	return window_skin_path;
}

void GameSystemDatabase::set_credits_staff_roll_id(const godot::String &p_id) {
	credits_staff_roll_id = p_id;
}

godot::String GameSystemDatabase::get_credits_staff_roll_id() const {
	return credits_staff_roll_id;
}

void GameSystemDatabase::set_ship_walk_graphic_path(const godot::String &p_path) { ship_walk_graphic_path = p_path.strip_edges(); }
godot::String GameSystemDatabase::get_ship_walk_graphic_path() const { return ship_walk_graphic_path; }
void GameSystemDatabase::set_ship_start_map_id(const godot::String &p_id) { ship_start_map_id = p_id.strip_edges(); }
godot::String GameSystemDatabase::get_ship_start_map_id() const { return ship_start_map_id; }
void GameSystemDatabase::set_ship_start_pos_x(int32_t p_x) { ship_start_pos_x = p_x; }
int32_t GameSystemDatabase::get_ship_start_pos_x() const { return ship_start_pos_x; }
void GameSystemDatabase::set_ship_start_pos_y(int32_t p_y) { ship_start_pos_y = p_y; }
int32_t GameSystemDatabase::get_ship_start_pos_y() const { return ship_start_pos_y; }

void GameSystemDatabase::set_airship_walk_graphic_path(const godot::String &p_path) { airship_walk_graphic_path = p_path.strip_edges(); }
godot::String GameSystemDatabase::get_airship_walk_graphic_path() const { return airship_walk_graphic_path; }
void GameSystemDatabase::set_airship_start_map_id(const godot::String &p_id) { airship_start_map_id = p_id.strip_edges(); }
godot::String GameSystemDatabase::get_airship_start_map_id() const { return airship_start_map_id; }
void GameSystemDatabase::set_airship_start_pos_x(int32_t p_x) { airship_start_pos_x = p_x; }
int32_t GameSystemDatabase::get_airship_start_pos_x() const { return airship_start_pos_x; }
void GameSystemDatabase::set_airship_start_pos_y(int32_t p_y) { airship_start_pos_y = p_y; }
int32_t GameSystemDatabase::get_airship_start_pos_y() const { return airship_start_pos_y; }

void GameSystemDatabase::set_gameover_image_path(const godot::String &p_path) { gameover_image_path = p_path.strip_edges(); }
godot::String GameSystemDatabase::get_gameover_image_path() const { return gameover_image_path; }
void GameSystemDatabase::set_save_file_count(int32_t p_count) { save_file_count = std::clamp(p_count, 4, 100); }
int32_t GameSystemDatabase::get_save_file_count() const { return save_file_count; }
void GameSystemDatabase::set_currency_unit(const godot::String &p_unit) { currency_unit = p_unit; }
godot::String GameSystemDatabase::get_currency_unit() const { return currency_unit; }
void GameSystemDatabase::set_max_gold(int64_t p_max_gold) { max_gold = std::clamp<int64_t>(p_max_gold, 0, 999999999999LL); }
int64_t GameSystemDatabase::get_max_gold() const { return max_gold; }
void GameSystemDatabase::set_use_equipment_ep(bool p_enabled) { use_equipment_ep = p_enabled; }
bool GameSystemDatabase::get_use_equipment_ep() const { return use_equipment_ep; }
void GameSystemDatabase::set_preemptive_rate_min(double p_rate) { preemptive_rate_min = std::clamp(p_rate, 0.0, 1.0); }
double GameSystemDatabase::get_preemptive_rate_min() const { return preemptive_rate_min; }
void GameSystemDatabase::set_preemptive_rate_max(double p_rate) { preemptive_rate_max = std::clamp(p_rate, 0.0, 1.0); }
double GameSystemDatabase::get_preemptive_rate_max() const { return preemptive_rate_max; }
void GameSystemDatabase::set_surprise_rate_min(double p_rate) { surprise_rate_min = std::clamp(p_rate, 0.0, 1.0); }
double GameSystemDatabase::get_surprise_rate_min() const { return surprise_rate_min; }
void GameSystemDatabase::set_surprise_rate_max(double p_rate) { surprise_rate_max = std::clamp(p_rate, 0.0, 1.0); }
double GameSystemDatabase::get_surprise_rate_max() const { return surprise_rate_max; }
void GameSystemDatabase::set_allow_slip_damage_ko(bool p_allow) { allow_slip_damage_ko = p_allow; }
bool GameSystemDatabase::get_allow_slip_damage_ko() const { return allow_slip_damage_ko; }
void GameSystemDatabase::set_battle_defeat_condition(int32_t p_cond) {
	battle_defeat_condition = std::clamp(p_cond, static_cast<int32_t>(BATTLE_DEFEAT_ALL_KO), static_cast<int32_t>(BATTLE_DEFEAT_LEADER_KO));
}
int32_t GameSystemDatabase::get_battle_defeat_condition() const { return battle_defeat_condition; }
void GameSystemDatabase::set_post_battle_recover_revive(bool p_v) { post_battle_recover_revive = p_v; }
bool GameSystemDatabase::get_post_battle_recover_revive() const { return post_battle_recover_revive; }
void GameSystemDatabase::set_post_battle_recover_hp(bool p_v) { post_battle_recover_hp = p_v; }
bool GameSystemDatabase::get_post_battle_recover_hp() const { return post_battle_recover_hp; }
void GameSystemDatabase::set_post_battle_recover_mp(bool p_v) { post_battle_recover_mp = p_v; }
bool GameSystemDatabase::get_post_battle_recover_mp() const { return post_battle_recover_mp; }
void GameSystemDatabase::set_reflect_multiplier_physical(double p_v) { reflect_multiplier_physical = std::max(0.0, p_v); }
double GameSystemDatabase::get_reflect_multiplier_physical() const { return reflect_multiplier_physical; }
void GameSystemDatabase::set_reflect_multiplier_magic(double p_v) { reflect_multiplier_magic = std::max(0.0, p_v); }
double GameSystemDatabase::get_reflect_multiplier_magic() const { return reflect_multiplier_magic; }
void GameSystemDatabase::set_reflect_multiplier_other(double p_v) { reflect_multiplier_other = std::max(0.0, p_v); }
double GameSystemDatabase::get_reflect_multiplier_other() const { return reflect_multiplier_other; }
void GameSystemDatabase::set_critical_ignore_element_resist(bool p_v) { critical_ignore_element_resist = p_v; }
bool GameSystemDatabase::get_critical_ignore_element_resist() const { return critical_ignore_element_resist; }
void GameSystemDatabase::set_initial_atb(double p_v) { initial_atb = std::clamp(p_v, 0.0, 100.0); }
double GameSystemDatabase::get_initial_atb() const { return initial_atb; }
void GameSystemDatabase::set_agility_atb_variance(double p_v) { agility_atb_variance = std::clamp(p_v, 0.0, 1.0); }
double GameSystemDatabase::get_agility_atb_variance() const { return agility_atb_variance; }
void GameSystemDatabase::set_idle_action_atb_cost_modifier(double p_v) { idle_action_atb_cost_modifier = std::clamp(p_v, -1.0, 10.0); }
double GameSystemDatabase::get_idle_action_atb_cost_modifier() const { return idle_action_atb_cost_modifier; }
void GameSystemDatabase::set_show_custom_stat_1(bool p_v) { show_custom_stat_1 = p_v; }
bool GameSystemDatabase::get_show_custom_stat_1() const { return show_custom_stat_1; }
void GameSystemDatabase::set_show_custom_stat_2(bool p_v) { show_custom_stat_2 = p_v; }
bool GameSystemDatabase::get_show_custom_stat_2() const { return show_custom_stat_2; }
void GameSystemDatabase::set_show_custom_stat_3(bool p_v) { show_custom_stat_3 = p_v; }
bool GameSystemDatabase::get_show_custom_stat_3() const { return show_custom_stat_3; }
void GameSystemDatabase::set_show_custom_stat_4(bool p_v) { show_custom_stat_4 = p_v; }
bool GameSystemDatabase::get_show_custom_stat_4() const { return show_custom_stat_4; }
void GameSystemDatabase::set_show_custom_stat_5(bool p_v) { show_custom_stat_5 = p_v; }
bool GameSystemDatabase::get_show_custom_stat_5() const { return show_custom_stat_5; }
bool GameSystemDatabase::is_custom_stat_shown(int32_t p_index) const {
	switch (p_index) {
		case 1: return show_custom_stat_1;
		case 2: return show_custom_stat_2;
		case 3: return show_custom_stat_3;
		case 4: return show_custom_stat_4;
		case 5: return show_custom_stat_5;
		default: return false;
	}
}
void GameSystemDatabase::set_stat_cap_max_hp(int64_t p_v) { stat_cap_max_hp = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_max_hp() const { return stat_cap_max_hp; }
void GameSystemDatabase::set_stat_cap_max_mp(int64_t p_v) { stat_cap_max_mp = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_max_mp() const { return stat_cap_max_mp; }
void GameSystemDatabase::set_stat_cap_attack(int64_t p_v) { stat_cap_attack = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_attack() const { return stat_cap_attack; }
void GameSystemDatabase::set_stat_cap_defense(int64_t p_v) { stat_cap_defense = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_defense() const { return stat_cap_defense; }
void GameSystemDatabase::set_stat_cap_magic_attack(int64_t p_v) { stat_cap_magic_attack = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_magic_attack() const { return stat_cap_magic_attack; }
void GameSystemDatabase::set_stat_cap_magic_defense(int64_t p_v) { stat_cap_magic_defense = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_magic_defense() const { return stat_cap_magic_defense; }
void GameSystemDatabase::set_stat_cap_agility(int64_t p_v) { stat_cap_agility = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_agility() const { return stat_cap_agility; }
void GameSystemDatabase::set_stat_cap_custom_1(int64_t p_v) { stat_cap_custom_1 = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_custom_1() const { return stat_cap_custom_1; }
void GameSystemDatabase::set_stat_cap_custom_2(int64_t p_v) { stat_cap_custom_2 = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_custom_2() const { return stat_cap_custom_2; }
void GameSystemDatabase::set_stat_cap_custom_3(int64_t p_v) { stat_cap_custom_3 = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_custom_3() const { return stat_cap_custom_3; }
void GameSystemDatabase::set_stat_cap_custom_4(int64_t p_v) { stat_cap_custom_4 = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_custom_4() const { return stat_cap_custom_4; }
void GameSystemDatabase::set_stat_cap_custom_5(int64_t p_v) { stat_cap_custom_5 = std::max<int64_t>(0, p_v); }
int64_t GameSystemDatabase::get_stat_cap_custom_5() const { return stat_cap_custom_5; }

int64_t GameSystemDatabase::get_stat_cap_for_dependent_stat(int32_t p_dep_stat) const {
	switch (p_dep_stat) {
		case DEP_STAT_MAX_HP: return stat_cap_max_hp;
		case DEP_STAT_MAX_MP: return stat_cap_max_mp;
		case DEP_STAT_ATTACK: return stat_cap_attack;
		case DEP_STAT_DEFENSE: return stat_cap_defense;
		case DEP_STAT_MAGIC_ATTACK: return stat_cap_magic_attack;
		case DEP_STAT_MAGIC_DEFENSE: return stat_cap_magic_defense;
		case DEP_STAT_AGILITY: return stat_cap_agility;
		case DEP_STAT_CUSTOM_1: return stat_cap_custom_1;
		case DEP_STAT_CUSTOM_2: return stat_cap_custom_2;
		case DEP_STAT_CUSTOM_3: return stat_cap_custom_3;
		case DEP_STAT_CUSTOM_4: return stat_cap_custom_4;
		case DEP_STAT_CUSTOM_5: return stat_cap_custom_5;
		default: return 0;
	}
}

void GameSystemDatabase::set_summon_limits(const godot::TypedArray<SummonLimitEntry> &p_entries) {
	summon_limits = p_entries;
}

godot::TypedArray<SummonLimitEntry> GameSystemDatabase::get_summon_limits() const {
	return summon_limits;
}

int32_t GameSystemDatabase::get_summon_limit_for_tag(const godot::String &p_tag) const {
	const godot::String target_tag = p_tag.strip_edges();
	for (int64_t i = 0; i < summon_limits.size(); ++i) {
		const godot::Ref<SummonLimitEntry> entry = summon_limits[i];
		if (!entry.is_valid()) {
			continue;
		}
		if (entry->get_tag_name().strip_edges() == target_tag) {
			return entry->get_max_count();
		}
	}
	return 0;
}

void GameSystemDatabase::set_enable_exp_level_diff_correction(bool p_v) { enable_exp_level_diff_correction = p_v; }
bool GameSystemDatabase::get_enable_exp_level_diff_correction() const { return enable_exp_level_diff_correction; }
void GameSystemDatabase::set_enable_gold_level_diff_correction(bool p_v) { enable_gold_level_diff_correction = p_v; }
bool GameSystemDatabase::get_enable_gold_level_diff_correction() const { return enable_gold_level_diff_correction; }
void GameSystemDatabase::set_use_item_slots(bool p_v) { use_item_slots = p_v; }
bool GameSystemDatabase::get_use_item_slots() const { return use_item_slots; }
void GameSystemDatabase::set_show_menu_teleport_command(bool p_v) { show_menu_teleport_command = p_v; }
bool GameSystemDatabase::get_show_menu_teleport_command() const { return show_menu_teleport_command; }
void GameSystemDatabase::set_show_menu_formation_command(bool p_v) { show_menu_formation_command = p_v; }
bool GameSystemDatabase::get_show_menu_formation_command() const { return show_menu_formation_command; }
void GameSystemDatabase::set_encyclopedia_show_completion_rate(bool p_v) { encyclopedia_show_completion_rate = p_v; }
bool GameSystemDatabase::get_encyclopedia_show_completion_rate() const { return encyclopedia_show_completion_rate; }
void GameSystemDatabase::set_encyclopedia_register_on_enemy_defeat(bool p_v) { encyclopedia_register_on_enemy_defeat = p_v; }
bool GameSystemDatabase::get_encyclopedia_register_on_enemy_defeat() const { return encyclopedia_register_on_enemy_defeat; }
void GameSystemDatabase::set_encyclopedia_enemy_order(const godot::PackedStringArray &p_ids) { encyclopedia_enemy_order = p_ids; }
godot::PackedStringArray GameSystemDatabase::get_encyclopedia_enemy_order() const { return encyclopedia_enemy_order; }
void GameSystemDatabase::set_encyclopedia_item_order(const godot::Array &p_entries) { encyclopedia_item_order = p_entries; }
godot::Array GameSystemDatabase::get_encyclopedia_item_order() const { return encyclopedia_item_order; }
void GameSystemDatabase::set_show_menu_enemy_encyclopedia_command(bool p_v) { show_menu_enemy_encyclopedia_command = p_v; }
bool GameSystemDatabase::get_show_menu_enemy_encyclopedia_command() const { return show_menu_enemy_encyclopedia_command; }
void GameSystemDatabase::set_show_menu_item_encyclopedia_command(bool p_v) { show_menu_item_encyclopedia_command = p_v; }
bool GameSystemDatabase::get_show_menu_item_encyclopedia_command() const { return show_menu_item_encyclopedia_command; }
void GameSystemDatabase::set_show_battle_auto_command(bool p_v) { show_battle_auto_command = p_v; }
bool GameSystemDatabase::get_show_battle_auto_command() const { return show_battle_auto_command; }
void GameSystemDatabase::set_name_input_unique_ally_ids(const godot::PackedStringArray &p_ids) { name_input_unique_ally_ids = p_ids; }
godot::PackedStringArray GameSystemDatabase::get_name_input_unique_ally_ids() const { return name_input_unique_ally_ids; }
void GameSystemDatabase::set_name_input_ng_words(const godot::PackedStringArray &p_words) { name_input_ng_words = p_words; }
godot::PackedStringArray GameSystemDatabase::get_name_input_ng_words() const { return name_input_ng_words; }
void GameSystemDatabase::set_show_menu_mastery_command(bool p_v) { show_menu_mastery_command = p_v; }
bool GameSystemDatabase::get_show_menu_mastery_command() const { return show_menu_mastery_command; }
void GameSystemDatabase::set_use_skill_slots(bool p_v) { use_skill_slots = p_v; }
bool GameSystemDatabase::get_use_skill_slots() const { return use_skill_slots; }
void GameSystemDatabase::set_use_skill_slot_cp(bool p_v) { use_skill_slot_cp = p_v; }
bool GameSystemDatabase::get_use_skill_slot_cp() const { return use_skill_slot_cp; }
void GameSystemDatabase::set_show_menu_job_command(bool p_v) { show_menu_job_command = p_v; }
bool GameSystemDatabase::get_show_menu_job_command() const { return show_menu_job_command; }
void GameSystemDatabase::set_job_system_mode(int32_t p_mode) { job_system_mode = std::clamp(p_mode, 0, 4); }
int32_t GameSystemDatabase::get_job_system_mode() const { return job_system_mode; }
void GameSystemDatabase::set_job_point_max_allocated_jobs(int32_t p_max) { job_point_max_allocated_jobs = std::clamp(p_max, 0, 999); }
int32_t GameSystemDatabase::get_job_point_max_allocated_jobs() const { return job_point_max_allocated_jobs; }
void GameSystemDatabase::set_job_tag_allocation_limits(const godot::TypedArray<JobTagAllocationLimitEntry> &p_entries) { job_tag_allocation_limits = p_entries; }
godot::TypedArray<JobTagAllocationLimitEntry> GameSystemDatabase::get_job_tag_allocation_limits() const { return job_tag_allocation_limits; }
godot::Ref<JobTagAllocationLimitEntry> GameSystemDatabase::get_job_tag_allocation_limit(const godot::String &p_tag) const {
	const godot::String target = p_tag.strip_edges();
	if (target.is_empty()) {
		return godot::Ref<JobTagAllocationLimitEntry>();
	}
	for (int64_t i = 0; i < job_tag_allocation_limits.size(); ++i) {
		const godot::Ref<JobTagAllocationLimitEntry> e = job_tag_allocation_limits[i];
		if (e.is_valid() && e->get_class_tag().strip_edges() == target) {
			return e;
		}
	}
	return godot::Ref<JobTagAllocationLimitEntry>();
}
void GameSystemDatabase::set_job_point_tag_filters(const godot::PackedStringArray &p_tags) { job_point_tag_filters = p_tags; }
godot::PackedStringArray GameSystemDatabase::get_job_point_tag_filters() const { return job_point_tag_filters; }

void GameSystemDatabase::set_forged_equipment_limit(int32_t p_limit) { forged_equipment_limit = std::clamp<int32_t>(p_limit, 100, 500); }
int32_t GameSystemDatabase::get_forged_equipment_limit() const { return forged_equipment_limit; }
void GameSystemDatabase::set_reset_gold_on_new_game_plus(bool p_v) { reset_gold_on_new_game_plus = p_v; }
bool GameSystemDatabase::get_reset_gold_on_new_game_plus() const { return reset_gold_on_new_game_plus; }
void GameSystemDatabase::set_ng_plus_count_int_var_key(const godot::String &p_key) { ng_plus_count_int_var_key = p_key; }
godot::String GameSystemDatabase::get_ng_plus_count_int_var_key() const { return ng_plus_count_int_var_key; }

void GameSystemDatabase::set_attack_power_multiplier(double p_v) { attack_power_multiplier = std::clamp(p_v, 0.5, 4.0); }
double GameSystemDatabase::get_attack_power_multiplier() const { return attack_power_multiplier; }
void GameSystemDatabase::set_defense_power_multiplier(double p_v) { defense_power_multiplier = std::clamp(p_v, 0.25, 4.0); }
double GameSystemDatabase::get_defense_power_multiplier() const { return defense_power_multiplier; }
void GameSystemDatabase::set_critical_power_multiplier(double p_v) { critical_power_multiplier = std::clamp(p_v, 1.0, 6.0); }
double GameSystemDatabase::get_critical_power_multiplier() const { return critical_power_multiplier; }
void GameSystemDatabase::set_critical_defense_multiplier(double p_v) { critical_defense_multiplier = std::clamp(p_v, 0.0, 1.0); }
double GameSystemDatabase::get_critical_defense_multiplier() const { return critical_defense_multiplier; }
void GameSystemDatabase::set_dual_wield_power_multiplier(double p_v) { dual_wield_power_multiplier = std::clamp(p_v, 0.0, 1.0); }
double GameSystemDatabase::get_dual_wield_power_multiplier() const { return dual_wield_power_multiplier; }

void GameSystemDatabase::set_hit_rate_script(const godot::String &p_script) { hit_rate_script = p_script; }
godot::String GameSystemDatabase::get_hit_rate_script() const { return hit_rate_script; }
void GameSystemDatabase::set_critical_rate_script(const godot::String &p_script) { critical_rate_script = p_script; }
godot::String GameSystemDatabase::get_critical_rate_script() const { return critical_rate_script; }
void GameSystemDatabase::set_status_inflict_rate_script(const godot::String &p_script) { status_inflict_rate_script = p_script; }
godot::String GameSystemDatabase::get_status_inflict_rate_script() const { return status_inflict_rate_script; }
void GameSystemDatabase::set_status_duration_script(const godot::String &p_script) { status_duration_script = p_script; }
godot::String GameSystemDatabase::get_status_duration_script() const { return status_duration_script; }

void GameSystemDatabase::set_back_row_stat_changes(const godot::Ref<StatModifierProfile> &p_profile) { back_row_stat_changes = p_profile; }
godot::Ref<StatModifierProfile> GameSystemDatabase::get_back_row_stat_changes() const { return back_row_stat_changes; }

void GameSystemDatabase::set_battle_start_transition_type(int32_t p_type) { battle_start_transition_type = std::clamp<int32_t>(p_type, 0, 24); }
int32_t GameSystemDatabase::get_battle_start_transition_type() const { return battle_start_transition_type; }
void GameSystemDatabase::set_battle_start_fade_color_r(int32_t p_r) { battle_start_fade_color_r = std::clamp<int32_t>(p_r, 0, 255); }
int32_t GameSystemDatabase::get_battle_start_fade_color_r() const { return battle_start_fade_color_r; }
void GameSystemDatabase::set_battle_start_fade_color_g(int32_t p_g) { battle_start_fade_color_g = std::clamp<int32_t>(p_g, 0, 255); }
int32_t GameSystemDatabase::get_battle_start_fade_color_g() const { return battle_start_fade_color_g; }
void GameSystemDatabase::set_battle_start_fade_color_b(int32_t p_b) { battle_start_fade_color_b = std::clamp<int32_t>(p_b, 0, 255); }
int32_t GameSystemDatabase::get_battle_start_fade_color_b() const { return battle_start_fade_color_b; }

int32_t GameSystemDatabase::get_default_formation_row(int32_t p_party_size, int32_t p_member_index) {
	const int32_t count = std::clamp(p_party_size, MIN_PARTY_MEMBERS, MAX_PARTY_MEMBERS_LIMIT);
	const int32_t idx = std::clamp(p_member_index, 0, count - 1);
	const int32_t num_cols = (count <= 2) ? count : std::clamp((count + 1) / 2, 1, 5);
	return std::clamp(idx / num_cols, 0, 1);
}

int32_t GameSystemDatabase::get_default_formation_col(int32_t p_party_size, int32_t p_member_index) {
	const int32_t count = std::clamp(p_party_size, MIN_PARTY_MEMBERS, MAX_PARTY_MEMBERS_LIMIT);
	const int32_t idx = std::clamp(p_member_index, 0, count - 1);
	const int32_t num_cols = (count <= 2) ? count : std::clamp((count + 1) / 2, 1, 5);
	return std::clamp(idx % num_cols, 0, 4);
}

void GameSystemDatabase::set_party_formation_rows(const godot::PackedInt32Array &p_rows) {
	party_formation_rows = p_rows;
}

godot::PackedInt32Array GameSystemDatabase::get_party_formation_rows() const {
	return party_formation_rows;
}

void GameSystemDatabase::set_party_formation_cols(const godot::PackedInt32Array &p_cols) {
	party_formation_cols = p_cols;
}

godot::PackedInt32Array GameSystemDatabase::get_party_formation_cols() const {
	return party_formation_cols;
}

int32_t GameSystemDatabase::get_party_member_row(int32_t p_party_size, int32_t p_member_index) const {
	const int32_t count = std::clamp(p_party_size, MIN_PARTY_MEMBERS, MAX_PARTY_MEMBERS_LIMIT);
	const int32_t idx = std::clamp(p_member_index, 0, MAX_PARTY_MEMBERS_LIMIT - 1);
	const int64_t flat = static_cast<int64_t>(count - 1) * MAX_PARTY_MEMBERS_LIMIT + idx;
	if (flat >= 0 && flat < party_formation_rows.size() && party_formation_rows[flat] >= 0) {
		return std::clamp(party_formation_rows[flat], 0, 1);
	}
	return get_default_formation_row(count, idx);
}

int32_t GameSystemDatabase::get_party_member_col(int32_t p_party_size, int32_t p_member_index) const {
	const int32_t count = std::clamp(p_party_size, MIN_PARTY_MEMBERS, MAX_PARTY_MEMBERS_LIMIT);
	const int32_t idx = std::clamp(p_member_index, 0, MAX_PARTY_MEMBERS_LIMIT - 1);
	const int64_t flat = static_cast<int64_t>(count - 1) * MAX_PARTY_MEMBERS_LIMIT + idx;
	if (flat >= 0 && flat < party_formation_cols.size() && party_formation_cols[flat] >= 0) {
		return std::clamp(party_formation_cols[flat], 0, 4);
	}
	return get_default_formation_col(count, idx);
}

void GameSystemDatabase::set_party_member_row(int32_t p_party_size, int32_t p_member_index, int32_t p_row) {
	const int32_t count = std::clamp(p_party_size, MIN_PARTY_MEMBERS, MAX_PARTY_MEMBERS_LIMIT);
	const int32_t idx = std::clamp(p_member_index, 0, MAX_PARTY_MEMBERS_LIMIT - 1);
	const int64_t total_size = static_cast<int64_t>(MAX_PARTY_MEMBERS_LIMIT) * MAX_PARTY_MEMBERS_LIMIT;
	if (party_formation_rows.size() < total_size) {
		const int64_t prev_size = party_formation_rows.size();
		party_formation_rows.resize(total_size);
		for (int64_t f = prev_size; f < total_size; ++f) {
			const int32_t c = static_cast<int32_t>(f / MAX_PARTY_MEMBERS_LIMIT) + 1;
			const int32_t m = static_cast<int32_t>(f % MAX_PARTY_MEMBERS_LIMIT);
			party_formation_rows.set(f, get_default_formation_row(c, m));
		}
	}
	const int64_t flat = static_cast<int64_t>(count - 1) * MAX_PARTY_MEMBERS_LIMIT + idx;
	party_formation_rows.set(flat, std::clamp(p_row, 0, 1));
}

void GameSystemDatabase::set_party_member_col(int32_t p_party_size, int32_t p_member_index, int32_t p_col) {
	const int32_t count = std::clamp(p_party_size, MIN_PARTY_MEMBERS, MAX_PARTY_MEMBERS_LIMIT);
	const int32_t idx = std::clamp(p_member_index, 0, MAX_PARTY_MEMBERS_LIMIT - 1);
	const int64_t total_size = static_cast<int64_t>(MAX_PARTY_MEMBERS_LIMIT) * MAX_PARTY_MEMBERS_LIMIT;
	if (party_formation_cols.size() < total_size) {
		const int64_t prev_size = party_formation_cols.size();
		party_formation_cols.resize(total_size);
		for (int64_t f = prev_size; f < total_size; ++f) {
			const int32_t c = static_cast<int32_t>(f / MAX_PARTY_MEMBERS_LIMIT) + 1;
			const int32_t m = static_cast<int32_t>(f % MAX_PARTY_MEMBERS_LIMIT);
			party_formation_cols.set(f, get_default_formation_col(c, m));
		}
	}
	const int64_t flat = static_cast<int64_t>(count - 1) * MAX_PARTY_MEMBERS_LIMIT + idx;
	party_formation_cols.set(flat, std::clamp(p_col, 0, 4));
}

void GameSystemDatabase::reset_party_formations_to_default() {
	const int64_t total_size = static_cast<int64_t>(MAX_PARTY_MEMBERS_LIMIT) * MAX_PARTY_MEMBERS_LIMIT;
	party_formation_rows.resize(total_size);
	party_formation_cols.resize(total_size);
	for (int32_t c = MIN_PARTY_MEMBERS; c <= MAX_PARTY_MEMBERS_LIMIT; ++c) {
		for (int32_t m = 0; m < MAX_PARTY_MEMBERS_LIMIT; ++m) {
			const int64_t flat = static_cast<int64_t>(c - 1) * MAX_PARTY_MEMBERS_LIMIT + m;
			party_formation_rows.set(flat, get_default_formation_row(c, m));
			party_formation_cols.set(flat, get_default_formation_col(c, m));
		}
	}
}

int32_t GameSystemDatabase::calculate_level_diff_coeff(double p_enemy_level, double p_party_avg_level) {
	const double enemy_lv = std::max(0.0, p_enemy_level);
	const double party_avg = std::max(0.0, p_party_avg_level);
	double raw_coeff = 0.0;
	if (party_avg < 21.0) {
		raw_coeff = (enemy_lv - party_avg) / 4.0;
	} else {
		const double denom = enemy_lv + party_avg;
		if (denom <= 1e-9) {
			raw_coeff = 0.0;
		} else {
			raw_coeff = 20.0 * (enemy_lv / denom) - 10.0;
		}
	}
	const int64_t rounded = static_cast<int64_t>(std::llround(raw_coeff));
	return static_cast<int32_t>(std::clamp<int64_t>(rounded, -5, 5));
}

int32_t GameSystemDatabase::apply_level_diff_reward_correction(int32_t p_base_amount, double p_enemy_level, double p_party_avg_level) {
	if (p_base_amount <= 0) {
		return 0;
	}
	const int32_t coeff = calculate_level_diff_coeff(p_enemy_level, p_party_avg_level);
	const double scaled = static_cast<double>(p_base_amount) * std::pow(5.0 / 4.0, static_cast<double>(coeff));
	const int64_t rounded = static_cast<int64_t>(std::llround(scaled));
	return static_cast<int32_t>(std::clamp<int64_t>(rounded, 0, 2147483647LL));
}

} // namespace hrpg
