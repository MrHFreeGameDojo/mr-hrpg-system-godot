#include "game_system_database.h"

#include <algorithm>

namespace hrpg {

void GameSystemDatabase::_bind_methods() {
	using namespace godot;

	ADD_GROUP("Game Info", "");

	ClassDB::bind_method(D_METHOD("set_game_name", "name"), &GameSystemDatabase::set_game_name);
	ClassDB::bind_method(D_METHOD("get_game_name"), &GameSystemDatabase::get_game_name);
	ADD_PROPERTY(
			PropertyInfo(Variant::STRING, "game_name"),
			"set_game_name",
			"get_game_name");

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

	ADD_GROUP("Window / UI", "");

	ClassDB::bind_method(D_METHOD("set_window_skin_path", "path"), &GameSystemDatabase::set_window_skin_path);
	ClassDB::bind_method(D_METHOD("get_window_skin_path"), &GameSystemDatabase::get_window_skin_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "window_skin_path"), "set_window_skin_path", "get_window_skin_path");

	BIND_CONSTANT(MIN_PARTY_MEMBERS);
	BIND_CONSTANT(MAX_PARTY_MEMBERS_LIMIT);
}

void GameSystemDatabase::set_game_name(const godot::String &p_name) {
	game_name = p_name;
}

godot::String GameSystemDatabase::get_game_name() const {
	return game_name;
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

} // namespace hrpg
