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
					"AllyAttack:0,EnemyAttack:1,AllyHeal:2,EnemyHeal:3,EnemyBuff:4,EnemyDebuff:5,EnemyItem:6"),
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
			static_cast<int32_t>(JAMMER_TRIGGER_ENEMY_ITEM));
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
