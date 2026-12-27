#include "battle_difficulty_database.h"

#include <algorithm>

namespace hrpg {

// ============================================================================
// BattleDifficultyData
// ============================================================================

void BattleDifficultyData::_bind_methods() {
	using namespace godot;

#define BIND_DIFF_RATE_PROP(name)                                                                           \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &BattleDifficultyData::set_##name);               \
	ClassDB::bind_method(D_METHOD("get_" #name), &BattleDifficultyData::get_##name);                        \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, "-1.0,100.0,0.01"), "set_" #name, "get_" #name)

	ClassDB::bind_static_method("BattleDifficultyData", D_METHOD("rate_to_multiplier", "rate"), &BattleDifficultyData::rate_to_multiplier);

	ClassDB::bind_method(D_METHOD("set_difficulty_id", "id"), &BattleDifficultyData::set_difficulty_id);
	ClassDB::bind_method(D_METHOD("get_difficulty_id"), &BattleDifficultyData::get_difficulty_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "difficulty_id"), "set_difficulty_id", "get_difficulty_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &BattleDifficultyData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &BattleDifficultyData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_description", "description"), &BattleDifficultyData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &BattleDifficultyData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description"), "set_description", "get_description");

	BIND_DIFF_RATE_PROP(max_hp_rate);
	BIND_DIFF_RATE_PROP(max_mp_rate);
	BIND_DIFF_RATE_PROP(attack_rate);
	BIND_DIFF_RATE_PROP(defense_rate);
	BIND_DIFF_RATE_PROP(magic_attack_rate);
	BIND_DIFF_RATE_PROP(magic_defense_rate);
	BIND_DIFF_RATE_PROP(agility_rate);
	BIND_DIFF_RATE_PROP(critical_rate);
	BIND_DIFF_RATE_PROP(custom_stat_1_rate);
	BIND_DIFF_RATE_PROP(custom_stat_2_rate);
	BIND_DIFF_RATE_PROP(custom_stat_3_rate);
	BIND_DIFF_RATE_PROP(custom_stat_4_rate);
	BIND_DIFF_RATE_PROP(custom_stat_5_rate);
	BIND_DIFF_RATE_PROP(full_heal_block_rate);

	ClassDB::bind_method(D_METHOD("set_escape_mode", "mode"), &BattleDifficultyData::set_escape_mode);
	ClassDB::bind_method(D_METHOD("get_escape_mode"), &BattleDifficultyData::get_escape_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "escape_mode", PROPERTY_HINT_ENUM, "Unchanged:0,Guaranteed:1,Forbidden:2,Rate:3"),
			"set_escape_mode",
			"get_escape_mode");

	BIND_DIFF_RATE_PROP(escape_rate_modifier);

	ClassDB::bind_method(D_METHOD("set_post_battle_recovery_mode", "mode"), &BattleDifficultyData::set_post_battle_recovery_mode);
	ClassDB::bind_method(D_METHOD("get_post_battle_recovery_mode"), &BattleDifficultyData::get_post_battle_recovery_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "post_battle_recovery_mode", PROPERTY_HINT_ENUM, "Unchanged:0,Modified:1"),
			"set_post_battle_recovery_mode",
			"get_post_battle_recovery_mode");

	ClassDB::bind_method(D_METHOD("set_post_battle_revive", "enabled"), &BattleDifficultyData::set_post_battle_revive);
	ClassDB::bind_method(D_METHOD("get_post_battle_revive"), &BattleDifficultyData::get_post_battle_revive);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "post_battle_revive"), "set_post_battle_revive", "get_post_battle_revive");

	ClassDB::bind_method(D_METHOD("set_post_battle_full_hp", "enabled"), &BattleDifficultyData::set_post_battle_full_hp);
	ClassDB::bind_method(D_METHOD("get_post_battle_full_hp"), &BattleDifficultyData::get_post_battle_full_hp);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "post_battle_full_hp"), "set_post_battle_full_hp", "get_post_battle_full_hp");

	ClassDB::bind_method(D_METHOD("set_post_battle_full_mp", "enabled"), &BattleDifficultyData::set_post_battle_full_mp);
	ClassDB::bind_method(D_METHOD("get_post_battle_full_mp"), &BattleDifficultyData::get_post_battle_full_mp);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "post_battle_full_mp"), "set_post_battle_full_mp", "get_post_battle_full_mp");

	ClassDB::bind_method(D_METHOD("set_selectable_flag_key", "key"), &BattleDifficultyData::set_selectable_flag_key);
	ClassDB::bind_method(D_METHOD("get_selectable_flag_key"), &BattleDifficultyData::get_selectable_flag_key);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "selectable_flag_key"), "set_selectable_flag_key", "get_selectable_flag_key");

	BIND_CONSTANT(ESCAPE_MODE_UNCHANGED);
	BIND_CONSTANT(ESCAPE_MODE_GUARANTEED);
	BIND_CONSTANT(ESCAPE_MODE_FORBIDDEN);
	BIND_CONSTANT(ESCAPE_MODE_RATE);
	BIND_CONSTANT(POST_BATTLE_RECOVERY_UNCHANGED);
	BIND_CONSTANT(POST_BATTLE_RECOVERY_MODIFIED);

#undef BIND_DIFF_RATE_PROP
}

double BattleDifficultyData::rate_to_multiplier(double p_rate) {
	return std::max(0.0, 1.0 + p_rate);
}

void BattleDifficultyData::set_difficulty_id(const godot::String &p_id) { difficulty_id = p_id.strip_edges(); }
godot::String BattleDifficultyData::get_difficulty_id() const { return difficulty_id; }
void BattleDifficultyData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String BattleDifficultyData::get_display_name() const { return display_name; }
void BattleDifficultyData::set_description(const godot::String &p_desc) { description = p_desc; }
godot::String BattleDifficultyData::get_description() const { return description; }

void BattleDifficultyData::set_max_hp_rate(double p_v) { max_hp_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_max_hp_rate() const { return max_hp_rate; }
void BattleDifficultyData::set_max_mp_rate(double p_v) { max_mp_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_max_mp_rate() const { return max_mp_rate; }
void BattleDifficultyData::set_attack_rate(double p_v) { attack_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_attack_rate() const { return attack_rate; }
void BattleDifficultyData::set_defense_rate(double p_v) { defense_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_defense_rate() const { return defense_rate; }
void BattleDifficultyData::set_magic_attack_rate(double p_v) { magic_attack_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_magic_attack_rate() const { return magic_attack_rate; }
void BattleDifficultyData::set_magic_defense_rate(double p_v) { magic_defense_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_magic_defense_rate() const { return magic_defense_rate; }
void BattleDifficultyData::set_agility_rate(double p_v) { agility_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_agility_rate() const { return agility_rate; }
void BattleDifficultyData::set_critical_rate(double p_v) { critical_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_critical_rate() const { return critical_rate; }
void BattleDifficultyData::set_custom_stat_1_rate(double p_v) { custom_stat_1_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_custom_stat_1_rate() const { return custom_stat_1_rate; }
void BattleDifficultyData::set_custom_stat_2_rate(double p_v) { custom_stat_2_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_custom_stat_2_rate() const { return custom_stat_2_rate; }
void BattleDifficultyData::set_custom_stat_3_rate(double p_v) { custom_stat_3_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_custom_stat_3_rate() const { return custom_stat_3_rate; }
void BattleDifficultyData::set_custom_stat_4_rate(double p_v) { custom_stat_4_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_custom_stat_4_rate() const { return custom_stat_4_rate; }
void BattleDifficultyData::set_custom_stat_5_rate(double p_v) { custom_stat_5_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_custom_stat_5_rate() const { return custom_stat_5_rate; }
void BattleDifficultyData::set_full_heal_block_rate(double p_v) { full_heal_block_rate = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_full_heal_block_rate() const { return full_heal_block_rate; }

void BattleDifficultyData::set_escape_mode(int32_t p_mode) {
	escape_mode = std::clamp(p_mode, static_cast<int32_t>(ESCAPE_MODE_UNCHANGED), static_cast<int32_t>(ESCAPE_MODE_RATE));
}
int32_t BattleDifficultyData::get_escape_mode() const { return escape_mode; }
void BattleDifficultyData::set_escape_rate_modifier(double p_v) { escape_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double BattleDifficultyData::get_escape_rate_modifier() const { return escape_rate_modifier; }

void BattleDifficultyData::set_post_battle_recovery_mode(int32_t p_mode) {
	post_battle_recovery_mode = std::clamp(p_mode, static_cast<int32_t>(POST_BATTLE_RECOVERY_UNCHANGED), static_cast<int32_t>(POST_BATTLE_RECOVERY_MODIFIED));
}
int32_t BattleDifficultyData::get_post_battle_recovery_mode() const { return post_battle_recovery_mode; }
void BattleDifficultyData::set_post_battle_revive(bool p_v) { post_battle_revive = p_v; }
bool BattleDifficultyData::get_post_battle_revive() const { return post_battle_revive; }
void BattleDifficultyData::set_post_battle_full_hp(bool p_v) { post_battle_full_hp = p_v; }
bool BattleDifficultyData::get_post_battle_full_hp() const { return post_battle_full_hp; }
void BattleDifficultyData::set_post_battle_full_mp(bool p_v) { post_battle_full_mp = p_v; }
bool BattleDifficultyData::get_post_battle_full_mp() const { return post_battle_full_mp; }

void BattleDifficultyData::set_selectable_flag_key(const godot::String &p_key) { selectable_flag_key = p_key.strip_edges(); }
godot::String BattleDifficultyData::get_selectable_flag_key() const { return selectable_flag_key; }

// ============================================================================
// BattleDifficultyDatabase
// ============================================================================

void BattleDifficultyDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_difficulties", "difficulties"), &BattleDifficultyDatabase::set_difficulties);
	ClassDB::bind_method(D_METHOD("get_difficulties"), &BattleDifficultyDatabase::get_difficulties);
	const String arr_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":BattleDifficultyData";
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "difficulties", PROPERTY_HINT_ARRAY_TYPE, arr_hint),
			"set_difficulties",
			"get_difficulties");

	ClassDB::bind_method(D_METHOD("get_difficulty_by_id", "difficulty_id"), &BattleDifficultyDatabase::get_difficulty_by_id);
	ClassDB::bind_method(D_METHOD("get_difficulty_display_name", "difficulty_id"), &BattleDifficultyDatabase::get_difficulty_display_name);
}

void BattleDifficultyDatabase::set_difficulties(const godot::TypedArray<BattleDifficultyData> &p_list) {
	difficulties = p_list;
}

godot::TypedArray<BattleDifficultyData> BattleDifficultyDatabase::get_difficulties() const {
	return difficulties;
}

godot::Ref<BattleDifficultyData> BattleDifficultyDatabase::get_difficulty_by_id(const godot::String &p_id) const {
	const godot::String clean_id = p_id.strip_edges();
	if (clean_id.is_empty()) {
		return godot::Ref<BattleDifficultyData>();
	}
	for (int64_t i = 0; i < difficulties.size(); ++i) {
		const godot::Ref<BattleDifficultyData> d = difficulties[i];
		if (d.is_valid() && d->get_difficulty_id() == clean_id) {
			return d;
		}
	}
	return godot::Ref<BattleDifficultyData>();
}

godot::String BattleDifficultyDatabase::get_difficulty_display_name(const godot::String &p_id) const {
	const godot::Ref<BattleDifficultyData> d = get_difficulty_by_id(p_id);
	if (d.is_valid() && !d->get_display_name().is_empty()) {
		return d->get_display_name();
	}
	return p_id;
}

} // namespace hrpg
