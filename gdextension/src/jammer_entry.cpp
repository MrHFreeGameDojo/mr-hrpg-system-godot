#include "jammer_entry.h"

#include <algorithm>

namespace hrpg {

void JammerEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_trigger_type", "type"), &JammerEntry::set_trigger_type);
	ClassDB::bind_method(D_METHOD("get_trigger_type"), &JammerEntry::get_trigger_type);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"trigger_type",
					PROPERTY_HINT_ENUM,
					"AllyAttack:0,EnemyAttack:1,AllyHeal:2,EnemyHeal:3,EnemyBuff:4,EnemyDebuff:5,EnemyItem:6,BattleStart:7,TurnStart:8,TurnEnd:9,SelfTakeDamage:10,SelfEvade:11,SelfGuard:12,SelfDealDamage:13,SelfDealCritical:14,SelfDefeated:15,AllyDefeated:16,EnemyDefeated:17"),
			"set_trigger_type",
			"get_trigger_type");

	ClassDB::bind_method(D_METHOD("set_skill_id", "skill_id"), &JammerEntry::set_skill_id);
	ClassDB::bind_method(D_METHOD("get_skill_id"), &JammerEntry::get_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "skill_id"), "set_skill_id", "get_skill_id");

	ClassDB::bind_method(D_METHOD("set_element_filter_mode", "mode"), &JammerEntry::set_element_filter_mode);
	ClassDB::bind_method(D_METHOD("get_element_filter_mode"), &JammerEntry::get_element_filter_mode);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"element_filter_mode",
					PROPERTY_HINT_ENUM,
					"Any:0,PhysicalAll:1,MagicAll:2,Specific:3"),
			"set_element_filter_mode",
			"get_element_filter_mode");

	ClassDB::bind_method(D_METHOD("set_target_element_id", "element_id"), &JammerEntry::set_target_element_id);
	ClassDB::bind_method(D_METHOD("get_target_element_id"), &JammerEntry::get_target_element_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "target_element_id"), "set_target_element_id", "get_target_element_id");

	ClassDB::bind_method(D_METHOD("set_condition_id", "condition_id"), &JammerEntry::set_condition_id);
	ClassDB::bind_method(D_METHOD("get_condition_id"), &JammerEntry::get_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "condition_id"), "set_condition_id", "get_condition_id");

	ClassDB::bind_method(D_METHOD("set_trigger_rate", "rate"), &JammerEntry::set_trigger_rate);
	ClassDB::bind_method(D_METHOD("get_trigger_rate"), &JammerEntry::get_trigger_rate);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "trigger_rate", PROPERTY_HINT_RANGE, "0.0,1.0,0.01"), "set_trigger_rate", "get_trigger_rate");

	ClassDB::bind_method(D_METHOD("set_trigger_message", "message"), &JammerEntry::set_trigger_message);
	ClassDB::bind_method(D_METHOD("get_trigger_message"), &JammerEntry::get_trigger_message);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "trigger_message"), "set_trigger_message", "get_trigger_message");

	ClassDB::bind_method(D_METHOD("set_stat_source", "source"), &JammerEntry::set_stat_source);
	ClassDB::bind_method(D_METHOD("get_stat_source"), &JammerEntry::get_stat_source);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"stat_source",
					PROPERTY_HINT_ENUM,
					"Owner:0,Subject:1"),
			"set_stat_source",
			"get_stat_source");

	ClassDB::bind_method(D_METHOD("set_interrupt_flag", "flag"), &JammerEntry::set_interrupt_flag);
	ClassDB::bind_method(D_METHOD("get_interrupt_flag"), &JammerEntry::get_interrupt_flag);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "interrupt_flag"), "set_interrupt_flag", "get_interrupt_flag");

#define BIND_JAMMER_DOUBLE(prop, hint) \
	ClassDB::bind_method(D_METHOD("set_" #prop, "value"), &JammerEntry::set_##prop); \
	ClassDB::bind_method(D_METHOD("get_" #prop), &JammerEntry::get_##prop); \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #prop, PROPERTY_HINT_RANGE, hint), "set_" #prop, "get_" #prop)

	BIND_JAMMER_DOUBLE(self_hp_recover_flat, "0.0,9999999.0,0.1");
	BIND_JAMMER_DOUBLE(self_hp_recover_max_rate, "0.0,10.0,0.01");
	BIND_JAMMER_DOUBLE(self_hp_recover_level_rate, "0.0,9999.0,0.1");
	BIND_JAMMER_DOUBLE(self_mp_recover_flat, "0.0,9999999.0,0.1");
	BIND_JAMMER_DOUBLE(self_mp_recover_max_rate, "0.0,10.0,0.01");
	BIND_JAMMER_DOUBLE(self_mp_recover_level_rate, "0.0,9999.0,0.1");
	BIND_JAMMER_DOUBLE(self_tp_recover_flat, "0.0,9999999.0,0.1");
	BIND_JAMMER_DOUBLE(self_tp_recover_max_rate, "0.0,10.0,0.01");
	BIND_JAMMER_DOUBLE(self_tp_recover_level_rate, "0.0,9999.0,0.1");
#undef BIND_JAMMER_DOUBLE

	const String inflict_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusInflictEntry";
	const String remove_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusRemoveEntry";
	ClassDB::bind_method(D_METHOD("set_self_status_inflicts", "entries"), &JammerEntry::set_self_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_self_status_inflicts"), &JammerEntry::get_self_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "self_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_self_status_inflicts", "get_self_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_self_status_removes", "entries"), &JammerEntry::set_self_status_removes);
	ClassDB::bind_method(D_METHOD("get_self_status_removes"), &JammerEntry::get_self_status_removes);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "self_status_removes", PROPERTY_HINT_ARRAY_TYPE, remove_hint), "set_self_status_removes", "get_self_status_removes");

	ClassDB::bind_method(D_METHOD("has_self_effects"), &JammerEntry::has_self_effects);
	ClassDB::bind_method(D_METHOD("supports_interrupt"), &JammerEntry::supports_interrupt);
	ClassDB::bind_method(D_METHOD("is_interrupt_effective"), &JammerEntry::is_interrupt_effective);
	ClassDB::bind_method(D_METHOD("is_normal_attack"), &JammerEntry::is_normal_attack);
	ClassDB::bind_static_method("JammerEntry", D_METHOD("get_normal_attack_skill_id"), &JammerEntry::get_normal_attack_skill_id);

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
}

void JammerEntry::set_trigger_type(int32_t p_type) {
	trigger_type = std::clamp(
			p_type,
			static_cast<int32_t>(JAMMER_TRIGGER_ALLY_ATTACK),
			static_cast<int32_t>(JAMMER_TRIGGER_ENEMY_DEFEATED));
}

int32_t JammerEntry::get_trigger_type() const {
	return trigger_type;
}

void JammerEntry::set_skill_id(const godot::String &p_id) {
	skill_id = p_id.strip_edges();
}

godot::String JammerEntry::get_skill_id() const {
	return skill_id;
}

void JammerEntry::set_element_filter_mode(int32_t p_mode) {
	element_filter_mode = std::clamp(
			p_mode,
			static_cast<int32_t>(JAMMER_ELEMENT_ANY),
			static_cast<int32_t>(JAMMER_ELEMENT_SPECIFIC));
}

int32_t JammerEntry::get_element_filter_mode() const {
	return element_filter_mode;
}

void JammerEntry::set_target_element_id(const godot::String &p_id) {
	target_element_id = p_id.strip_edges();
}

godot::String JammerEntry::get_target_element_id() const {
	return target_element_id;
}

void JammerEntry::set_condition_id(const godot::String &p_id) {
	condition_id = p_id.strip_edges();
}

godot::String JammerEntry::get_condition_id() const {
	return condition_id;
}

void JammerEntry::set_trigger_rate(double p_rate) {
	trigger_rate = std::clamp(p_rate, 0.0, 1.0);
}

double JammerEntry::get_trigger_rate() const {
	return trigger_rate;
}

void JammerEntry::set_trigger_message(const godot::String &p_msg) {
	trigger_message = p_msg;
}

godot::String JammerEntry::get_trigger_message() const {
	return trigger_message;
}

void JammerEntry::set_stat_source(int32_t p_source) {
	stat_source = (p_source == JAMMER_STAT_SUBJECT) ? JAMMER_STAT_SUBJECT : JAMMER_STAT_OWNER;
}

int32_t JammerEntry::get_stat_source() const {
	return stat_source;
}

void JammerEntry::set_interrupt_flag(bool p_flag) {
	interrupt_flag = p_flag;
}

bool JammerEntry::get_interrupt_flag() const {
	return interrupt_flag;
}

void JammerEntry::set_self_hp_recover_flat(double p_v) { self_hp_recover_flat = std::max(0.0, p_v); }
double JammerEntry::get_self_hp_recover_flat() const { return self_hp_recover_flat; }
void JammerEntry::set_self_hp_recover_max_rate(double p_v) { self_hp_recover_max_rate = std::max(0.0, p_v); }
double JammerEntry::get_self_hp_recover_max_rate() const { return self_hp_recover_max_rate; }
void JammerEntry::set_self_hp_recover_level_rate(double p_v) { self_hp_recover_level_rate = std::max(0.0, p_v); }
double JammerEntry::get_self_hp_recover_level_rate() const { return self_hp_recover_level_rate; }

void JammerEntry::set_self_mp_recover_flat(double p_v) { self_mp_recover_flat = std::max(0.0, p_v); }
double JammerEntry::get_self_mp_recover_flat() const { return self_mp_recover_flat; }
void JammerEntry::set_self_mp_recover_max_rate(double p_v) { self_mp_recover_max_rate = std::max(0.0, p_v); }
double JammerEntry::get_self_mp_recover_max_rate() const { return self_mp_recover_max_rate; }
void JammerEntry::set_self_mp_recover_level_rate(double p_v) { self_mp_recover_level_rate = std::max(0.0, p_v); }
double JammerEntry::get_self_mp_recover_level_rate() const { return self_mp_recover_level_rate; }

void JammerEntry::set_self_tp_recover_flat(double p_v) { self_tp_recover_flat = std::max(0.0, p_v); }
double JammerEntry::get_self_tp_recover_flat() const { return self_tp_recover_flat; }
void JammerEntry::set_self_tp_recover_max_rate(double p_v) { self_tp_recover_max_rate = std::max(0.0, p_v); }
double JammerEntry::get_self_tp_recover_max_rate() const { return self_tp_recover_max_rate; }
void JammerEntry::set_self_tp_recover_level_rate(double p_v) { self_tp_recover_level_rate = std::max(0.0, p_v); }
double JammerEntry::get_self_tp_recover_level_rate() const { return self_tp_recover_level_rate; }

void JammerEntry::set_self_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { self_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> JammerEntry::get_self_status_inflicts() const { return self_status_inflicts; }
void JammerEntry::set_self_status_removes(const godot::TypedArray<StatusRemoveEntry> &p_entries) { self_status_removes = p_entries; }
godot::TypedArray<StatusRemoveEntry> JammerEntry::get_self_status_removes() const { return self_status_removes; }

bool JammerEntry::has_self_effects() const {
	return self_hp_recover_flat > 0.0 ||
			self_hp_recover_max_rate > 0.0 ||
			self_hp_recover_level_rate > 0.0 ||
			self_mp_recover_flat > 0.0 ||
			self_mp_recover_max_rate > 0.0 ||
			self_mp_recover_level_rate > 0.0 ||
			self_tp_recover_flat > 0.0 ||
			self_tp_recover_max_rate > 0.0 ||
			self_tp_recover_level_rate > 0.0 ||
			!self_status_inflicts.is_empty() ||
			!self_status_removes.is_empty();
}

bool JammerEntry::supports_interrupt() const {
	return trigger_type == JAMMER_TRIGGER_ENEMY_ATTACK || trigger_type == JAMMER_TRIGGER_ENEMY_ITEM;
}

bool JammerEntry::is_interrupt_effective() const {
	return interrupt_flag && supports_interrupt();
}

bool JammerEntry::is_normal_attack() const {
	return skill_id == godot::String(JAMMER_NORMAL_ATTACK_SKILL_ID);
}

godot::String JammerEntry::get_normal_attack_skill_id() {
	return godot::String(JAMMER_NORMAL_ATTACK_SKILL_ID);
}

} // namespace hrpg
