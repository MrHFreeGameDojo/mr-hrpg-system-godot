#include "forged_equipment_database.h"

#include <algorithm>
#include <cmath>

namespace hrpg {

namespace {

inline double round_2dec(double p_v) {
	return std::round(p_v * 100.0) / 100.0;
}

inline int32_t floor_i32(double p_v) {
	return static_cast<int32_t>(std::floor(p_v + 1e-9));
}

} // namespace

// ============================================================================
// ForgedEquipmentAffixCandidate
// ============================================================================

void ForgedEquipmentAffixCandidate::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_source_kind", "kind"), &ForgedEquipmentAffixCandidate::set_source_kind);
	ClassDB::bind_method(D_METHOD("get_source_kind"), &ForgedEquipmentAffixCandidate::get_source_kind);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "source_kind"), "set_source_kind", "get_source_kind");

	ClassDB::bind_method(D_METHOD("set_source_id", "id"), &ForgedEquipmentAffixCandidate::set_source_id);
	ClassDB::bind_method(D_METHOD("get_source_id"), &ForgedEquipmentAffixCandidate::get_source_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "source_id"), "set_source_id", "get_source_id");

	ClassDB::bind_method(D_METHOD("set_priority", "priority"), &ForgedEquipmentAffixCandidate::set_priority);
	ClassDB::bind_method(D_METHOD("get_priority"), &ForgedEquipmentAffixCandidate::get_priority);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "priority"), "set_priority", "get_priority");

	ClassDB::bind_method(D_METHOD("to_save_dict"), &ForgedEquipmentAffixCandidate::to_save_dict);
	ClassDB::bind_static_method("ForgedEquipmentAffixCandidate", D_METHOD("from_save_dict", "dict"), &ForgedEquipmentAffixCandidate::from_save_dict);
}

void ForgedEquipmentAffixCandidate::set_source_kind(int32_t p_kind) {
	source_kind = (p_kind == FORGED_AFFIX_SOURCE_SKILL) ? FORGED_AFFIX_SOURCE_SKILL : FORGED_AFFIX_SOURCE_EFFECT;
}
int32_t ForgedEquipmentAffixCandidate::get_source_kind() const { return source_kind; }

void ForgedEquipmentAffixCandidate::set_source_id(const godot::String &p_id) { source_id = p_id; }
godot::String ForgedEquipmentAffixCandidate::get_source_id() const { return source_id; }

void ForgedEquipmentAffixCandidate::set_priority(int32_t p_priority) { priority = std::max<int32_t>(1, p_priority); }
int32_t ForgedEquipmentAffixCandidate::get_priority() const { return priority; }

godot::Dictionary ForgedEquipmentAffixCandidate::to_save_dict() const {
	godot::Dictionary d;
	d["source_kind"] = source_kind;
	d["source_id"] = source_id;
	d["priority"] = priority;
	return d;
}

godot::Ref<ForgedEquipmentAffixCandidate> ForgedEquipmentAffixCandidate::from_save_dict(const godot::Dictionary &p_dict) {
	godot::Ref<ForgedEquipmentAffixCandidate> c;
	c.instantiate();
	c->set_source_kind(static_cast<int32_t>(p_dict.get("source_kind", 0)));
	c->set_source_id(godot::String(p_dict.get("source_id", "")));
	c->set_priority(static_cast<int32_t>(p_dict.get("priority", 1)));
	return c;
}

// ============================================================================
// ForgedEquipmentAffixSlot
// ============================================================================

void ForgedEquipmentAffixSlot::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_candidates", "candidates"), &ForgedEquipmentAffixSlot::set_candidates);
	ClassDB::bind_method(D_METHOD("get_candidates"), &ForgedEquipmentAffixSlot::get_candidates);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "candidates", PROPERTY_HINT_TYPE_STRING,
		String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ForgedEquipmentAffixCandidate"),
		"set_candidates", "get_candidates");
}

void ForgedEquipmentAffixSlot::set_candidates(const godot::TypedArray<ForgedEquipmentAffixCandidate> &p_candidates) {
	candidates = p_candidates;
}
godot::TypedArray<ForgedEquipmentAffixCandidate> ForgedEquipmentAffixSlot::get_candidates() const {
	return candidates;
}

// ============================================================================
// ForgedEquipmentEffectData
// ============================================================================

void ForgedEquipmentEffectData::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_effect_id", "id"), &ForgedEquipmentEffectData::set_effect_id);
	ClassDB::bind_method(D_METHOD("get_effect_id"), &ForgedEquipmentEffectData::get_effect_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "effect_id"), "set_effect_id", "get_effect_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &ForgedEquipmentEffectData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &ForgedEquipmentEffectData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_name_affix", "affix"), &ForgedEquipmentEffectData::set_name_affix);
	ClassDB::bind_method(D_METHOD("get_name_affix"), &ForgedEquipmentEffectData::get_name_affix);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "name_affix"), "set_name_affix", "get_name_affix");

	ClassDB::bind_method(D_METHOD("set_detail_description", "desc"), &ForgedEquipmentEffectData::set_detail_description);
	ClassDB::bind_method(D_METHOD("get_detail_description"), &ForgedEquipmentEffectData::get_detail_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "detail_description"), "set_detail_description", "get_detail_description");

#define BIND_LEVEL_STAT(name) \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &ForgedEquipmentEffectData::set_##name); \
	ClassDB::bind_method(D_METHOD("get_" #name), &ForgedEquipmentEffectData::get_##name); \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name), "set_" #name, "get_" #name);

	BIND_LEVEL_STAT(level_max_hp)
	BIND_LEVEL_STAT(level_max_mp)
	BIND_LEVEL_STAT(level_attack)
	BIND_LEVEL_STAT(level_defense)
	BIND_LEVEL_STAT(level_magic_attack)
	BIND_LEVEL_STAT(level_magic_defense)
	BIND_LEVEL_STAT(level_agility)
	BIND_LEVEL_STAT(level_custom_stat_1)
	BIND_LEVEL_STAT(level_custom_stat_2)
	BIND_LEVEL_STAT(level_custom_stat_3)
	BIND_LEVEL_STAT(level_custom_stat_4)
	BIND_LEVEL_STAT(level_custom_stat_5)
#undef BIND_LEVEL_STAT

	ClassDB::bind_method(D_METHOD("set_stat_changes", "profile"), &ForgedEquipmentEffectData::set_stat_changes);
	ClassDB::bind_method(D_METHOD("get_stat_changes"), &ForgedEquipmentEffectData::get_stat_changes);
	ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "stat_changes", PROPERTY_HINT_RESOURCE_TYPE, "StatModifierProfile"),
		"set_stat_changes", "get_stat_changes");

	ClassDB::bind_method(D_METHOD("build_level_stat_profile", "equip_level"), &ForgedEquipmentEffectData::build_level_stat_profile);
}

void ForgedEquipmentEffectData::set_effect_id(const godot::String &p_id) { effect_id = p_id; }
godot::String ForgedEquipmentEffectData::get_effect_id() const { return effect_id; }

void ForgedEquipmentEffectData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String ForgedEquipmentEffectData::get_display_name() const { return display_name; }

void ForgedEquipmentEffectData::set_name_affix(const godot::String &p_affix) { name_affix = p_affix; }
godot::String ForgedEquipmentEffectData::get_name_affix() const { return name_affix; }

void ForgedEquipmentEffectData::set_detail_description(const godot::String &p_desc) { detail_description = p_desc; }
godot::String ForgedEquipmentEffectData::get_detail_description() const { return detail_description; }

void ForgedEquipmentEffectData::set_level_max_hp(double p_v) { level_max_hp = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_max_hp() const { return level_max_hp; }
void ForgedEquipmentEffectData::set_level_max_mp(double p_v) { level_max_mp = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_max_mp() const { return level_max_mp; }
void ForgedEquipmentEffectData::set_level_attack(double p_v) { level_attack = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_attack() const { return level_attack; }
void ForgedEquipmentEffectData::set_level_defense(double p_v) { level_defense = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_defense() const { return level_defense; }
void ForgedEquipmentEffectData::set_level_magic_attack(double p_v) { level_magic_attack = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_magic_attack() const { return level_magic_attack; }
void ForgedEquipmentEffectData::set_level_magic_defense(double p_v) { level_magic_defense = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_magic_defense() const { return level_magic_defense; }
void ForgedEquipmentEffectData::set_level_agility(double p_v) { level_agility = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_agility() const { return level_agility; }
void ForgedEquipmentEffectData::set_level_custom_stat_1(double p_v) { level_custom_stat_1 = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_custom_stat_1() const { return level_custom_stat_1; }
void ForgedEquipmentEffectData::set_level_custom_stat_2(double p_v) { level_custom_stat_2 = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_custom_stat_2() const { return level_custom_stat_2; }
void ForgedEquipmentEffectData::set_level_custom_stat_3(double p_v) { level_custom_stat_3 = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_custom_stat_3() const { return level_custom_stat_3; }
void ForgedEquipmentEffectData::set_level_custom_stat_4(double p_v) { level_custom_stat_4 = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_custom_stat_4() const { return level_custom_stat_4; }
void ForgedEquipmentEffectData::set_level_custom_stat_5(double p_v) { level_custom_stat_5 = round_2dec(p_v); }
double ForgedEquipmentEffectData::get_level_custom_stat_5() const { return level_custom_stat_5; }

void ForgedEquipmentEffectData::set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile) {
	stat_changes = p_profile;
}
godot::Ref<StatModifierProfile> ForgedEquipmentEffectData::get_stat_changes() const {
	return stat_changes;
}

godot::Ref<StatModifierProfile> ForgedEquipmentEffectData::build_level_stat_profile(int32_t p_equip_level) const {
	godot::Ref<StatModifierProfile> p;
	const double lv = static_cast<double>(std::max<int32_t>(0, p_equip_level));
	if (lv <= 0.0) {
		return p;
	}
	p.instantiate();
	p->set_max_hp_flat(floor_i32(level_max_hp * lv));
	p->set_max_mp_flat(floor_i32(level_max_mp * lv));
	p->set_attack_flat(floor_i32(level_attack * lv));
	p->set_defense_flat(floor_i32(level_defense * lv));
	p->set_magic_attack_flat(floor_i32(level_magic_attack * lv));
	p->set_magic_defense_flat(floor_i32(level_magic_defense * lv));
	p->set_agility_flat(floor_i32(level_agility * lv));
	p->set_custom_stat_1_flat(floor_i32(level_custom_stat_1 * lv));
	p->set_custom_stat_2_flat(floor_i32(level_custom_stat_2 * lv));
	p->set_custom_stat_3_flat(floor_i32(level_custom_stat_3 * lv));
	p->set_custom_stat_4_flat(floor_i32(level_custom_stat_4 * lv));
	p->set_custom_stat_5_flat(floor_i32(level_custom_stat_5 * lv));
	return p;
}

// ============================================================================
// ForgedEquipmentEffectDatabase
// ============================================================================

void ForgedEquipmentEffectDatabase::_bind_methods() {
	using namespace godot;
	BIND_ENUM_CONSTANT(FORGED_AFFIX_SOURCE_EFFECT);
	BIND_ENUM_CONSTANT(FORGED_AFFIX_SOURCE_SKILL);

	ClassDB::bind_method(D_METHOD("set_effects", "effects"), &ForgedEquipmentEffectDatabase::set_effects);
	ClassDB::bind_method(D_METHOD("get_effects"), &ForgedEquipmentEffectDatabase::get_effects);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "effects", PROPERTY_HINT_TYPE_STRING,
		String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ForgedEquipmentEffectData"),
		"set_effects", "get_effects");

	ClassDB::bind_method(D_METHOD("get_effect_by_id", "id"), &ForgedEquipmentEffectDatabase::get_effect_by_id);
	ClassDB::bind_method(D_METHOD("get_effect_display_name", "id"), &ForgedEquipmentEffectDatabase::get_effect_display_name);
}

void ForgedEquipmentEffectDatabase::set_effects(const godot::TypedArray<ForgedEquipmentEffectData> &p_effects) {
	effects = p_effects;
}
godot::TypedArray<ForgedEquipmentEffectData> ForgedEquipmentEffectDatabase::get_effects() const {
	return effects;
}

godot::Ref<ForgedEquipmentEffectData> ForgedEquipmentEffectDatabase::get_effect_by_id(const godot::String &p_id) const {
	const godot::String key = p_id.strip_edges();
	if (key.is_empty()) {
		return godot::Ref<ForgedEquipmentEffectData>();
	}
	for (int64_t i = 0; i < effects.size(); ++i) {
		const godot::Ref<ForgedEquipmentEffectData> e = effects[i];
		if (e.is_valid() && e->get_effect_id() == key) {
			return e;
		}
	}
	return godot::Ref<ForgedEquipmentEffectData>();
}

godot::String ForgedEquipmentEffectDatabase::get_effect_display_name(const godot::String &p_id) const {
	const godot::Ref<ForgedEquipmentEffectData> e = get_effect_by_id(p_id);
	if (e.is_valid()) {
		return e->get_display_name();
	}
	return p_id;
}

// ============================================================================
// ForgedEquipmentInstance
// ============================================================================

void ForgedEquipmentInstance::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_instance_id", "id"), &ForgedEquipmentInstance::set_instance_id);
	ClassDB::bind_method(D_METHOD("get_instance_id"), &ForgedEquipmentInstance::get_instance_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "instance_id"), "set_instance_id", "get_instance_id");

	ClassDB::bind_method(D_METHOD("set_base_equipment_id", "id"), &ForgedEquipmentInstance::set_base_equipment_id);
	ClassDB::bind_method(D_METHOD("get_base_equipment_id"), &ForgedEquipmentInstance::get_base_equipment_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "base_equipment_id"), "set_base_equipment_id", "get_base_equipment_id");

	ClassDB::bind_method(D_METHOD("set_equip_level", "level"), &ForgedEquipmentInstance::set_equip_level);
	ClassDB::bind_method(D_METHOD("get_equip_level"), &ForgedEquipmentInstance::get_equip_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "equip_level"), "set_equip_level", "get_equip_level");

	ClassDB::bind_method(D_METHOD("set_affixes", "affixes"), &ForgedEquipmentInstance::set_affixes);
	ClassDB::bind_method(D_METHOD("get_affixes"), &ForgedEquipmentInstance::get_affixes);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "affixes", PROPERTY_HINT_TYPE_STRING,
		String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ForgedEquipmentAffixCandidate"),
		"set_affixes", "get_affixes");

	ClassDB::bind_method(D_METHOD("to_save_dict"), &ForgedEquipmentInstance::to_save_dict);
	ClassDB::bind_static_method("ForgedEquipmentInstance", D_METHOD("from_save_dict", "dict"), &ForgedEquipmentInstance::from_save_dict);

	BIND_CONSTANT(MAX_AFFIX_SLOTS);
	BIND_CONSTANT(MIN_EQUIP_LEVEL);
	BIND_CONSTANT(MAX_EQUIP_LEVEL);
}

void ForgedEquipmentInstance::set_instance_id(const godot::String &p_id) { instance_id = p_id; }
godot::String ForgedEquipmentInstance::get_instance_id() const { return instance_id; }

void ForgedEquipmentInstance::set_base_equipment_id(const godot::String &p_id) { base_equipment_id = p_id; }
godot::String ForgedEquipmentInstance::get_base_equipment_id() const { return base_equipment_id; }

void ForgedEquipmentInstance::set_equip_level(int32_t p_level) {
	equip_level = std::clamp<int32_t>(p_level, MIN_EQUIP_LEVEL, MAX_EQUIP_LEVEL);
}
int32_t ForgedEquipmentInstance::get_equip_level() const { return equip_level; }

void ForgedEquipmentInstance::set_affixes(const godot::TypedArray<ForgedEquipmentAffixCandidate> &p_affixes) {
	godot::TypedArray<ForgedEquipmentAffixCandidate> clamped;
	const int64_t limit = std::min<int64_t>(p_affixes.size(), MAX_AFFIX_SLOTS);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(p_affixes[i]);
	}
	affixes = clamped;
}
godot::TypedArray<ForgedEquipmentAffixCandidate> ForgedEquipmentInstance::get_affixes() const {
	return affixes;
}

godot::Dictionary ForgedEquipmentInstance::to_save_dict() const {
	godot::Dictionary d;
	d["instance_id"] = instance_id;
	d["base_equipment_id"] = base_equipment_id;
	d["equip_level"] = equip_level;
	godot::Array arr;
	for (int64_t i = 0; i < affixes.size(); ++i) {
		const godot::Ref<ForgedEquipmentAffixCandidate> c = affixes[i];
		if (c.is_valid()) {
			arr.push_back(c->to_save_dict());
		}
	}
	d["affixes"] = arr;
	return d;
}

godot::Ref<ForgedEquipmentInstance> ForgedEquipmentInstance::from_save_dict(const godot::Dictionary &p_dict) {
	godot::Ref<ForgedEquipmentInstance> inst;
	inst.instantiate();
	inst->set_instance_id(godot::String(p_dict.get("instance_id", "")));
	inst->set_base_equipment_id(godot::String(p_dict.get("base_equipment_id", "")));
	inst->set_equip_level(static_cast<int32_t>(p_dict.get("equip_level", 0)));
	godot::TypedArray<ForgedEquipmentAffixCandidate> list;
	const godot::Variant v = p_dict.get("affixes", godot::Array());
	if (v.get_type() == godot::Variant::ARRAY) {
		const godot::Array raw = v;
		const int64_t limit = std::min<int64_t>(raw.size(), MAX_AFFIX_SLOTS);
		for (int64_t i = 0; i < limit; ++i) {
			if (raw[i].get_type() == godot::Variant::DICTIONARY) {
				list.push_back(ForgedEquipmentAffixCandidate::from_save_dict(raw[i]));
			}
		}
	}
	inst->set_affixes(list);
	return inst;
}

} // namespace hrpg

VARIANT_ENUM_CAST(hrpg::ForgedAffixSourceKind);
