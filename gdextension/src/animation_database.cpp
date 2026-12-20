#include "animation_database.h"

#include <algorithm>
#include <cmath>
#include <random>

namespace hrpg {

// ============================================================================
// AnimationSeEntry
// ============================================================================

void AnimationSeEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_se_id", "se_id"), &AnimationSeEntry::set_se_id);
	ClassDB::bind_method(D_METHOD("get_se_id"), &AnimationSeEntry::get_se_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "se_id"), "set_se_id", "get_se_id");

	ClassDB::bind_method(D_METHOD("set_frame", "frame"), &AnimationSeEntry::set_frame);
	ClassDB::bind_method(D_METHOD("get_frame"), &AnimationSeEntry::get_frame);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "frame", PROPERTY_HINT_RANGE, "0,9999,1"), "set_frame", "get_frame");
}

void AnimationSeEntry::set_se_id(const godot::String &p_id) { se_id = p_id.strip_edges(); }
godot::String AnimationSeEntry::get_se_id() const { return se_id; }
void AnimationSeEntry::set_frame(int32_t p_frame) { frame = std::max(0, p_frame); }
int32_t AnimationSeEntry::get_frame() const { return frame; }

// ============================================================================
// SkillAnimationEntry
// ============================================================================

void SkillAnimationEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_mode", "mode"), &SkillAnimationEntry::set_mode);
	ClassDB::bind_method(D_METHOD("get_mode"), &SkillAnimationEntry::get_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "mode", PROPERTY_HINT_ENUM, "None:0,NormalAttack:1,Set:2"),
			"set_mode",
			"get_mode");

	ClassDB::bind_method(D_METHOD("set_animation_set_id", "set_id"), &SkillAnimationEntry::set_animation_set_id);
	ClassDB::bind_method(D_METHOD("get_animation_set_id"), &SkillAnimationEntry::get_animation_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "animation_set_id"), "set_animation_set_id", "get_animation_set_id");

	BIND_CONSTANT(SKILL_ANIM_MODE_NONE);
	BIND_CONSTANT(SKILL_ANIM_MODE_NORMAL_ATTACK);
	BIND_CONSTANT(SKILL_ANIM_MODE_SET);
}

void SkillAnimationEntry::set_mode(int32_t p_mode) { mode = std::clamp(p_mode, 0, 2); }
int32_t SkillAnimationEntry::get_mode() const { return mode; }
void SkillAnimationEntry::set_animation_set_id(const godot::String &p_id) { animation_set_id = p_id.strip_edges(); }
godot::String SkillAnimationEntry::get_animation_set_id() const { return animation_set_id; }

// ============================================================================
// AnimationPartData
// ============================================================================

void AnimationPartData::_bind_methods() {
	using namespace godot;

#define BIND_STR(name)                                                                       \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &AnimationPartData::set_##name);   \
	ClassDB::bind_method(D_METHOD("get_" #name), &AnimationPartData::get_##name);            \
	ADD_PROPERTY(PropertyInfo(Variant::STRING, #name), "set_" #name, "get_" #name)

#define BIND_FLOAT(name, hint)                                                               \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &AnimationPartData::set_##name);   \
	ClassDB::bind_method(D_METHOD("get_" #name), &AnimationPartData::get_##name);            \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, hint), "set_" #name, "get_" #name)

	ClassDB::bind_static_method("AnimationPartData", D_METHOD("roll_range_safe", "min_val", "max_val"), &AnimationPartData::roll_range_safe);

	ADD_GROUP("Basic", "");
	BIND_STR(part_id);
	BIND_STR(display_name);
	BIND_STR(effect_file);
	ClassDB::bind_method(D_METHOD("set_next_part_wait_frames", "frames"), &AnimationPartData::set_next_part_wait_frames);
	ClassDB::bind_method(D_METHOD("get_next_part_wait_frames"), &AnimationPartData::get_next_part_wait_frames);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "next_part_wait_frames", PROPERTY_HINT_RANGE, "0,99999,1"), "set_next_part_wait_frames", "get_next_part_wait_frames");

	ADD_GROUP("Start Point", "");
	ClassDB::bind_method(D_METHOD("set_start_target_type", "value"), &AnimationPartData::set_start_target_type);
	ClassDB::bind_method(D_METHOD("get_start_target_type"), &AnimationPartData::get_start_target_type);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "start_target_type", PROPERTY_HINT_ENUM, "Actor:0,Target:1,ScreenCenter:2,AllTargets:3"), "set_start_target_type", "get_start_target_type");

	ClassDB::bind_method(D_METHOD("set_start_anchor_pos", "value"), &AnimationPartData::set_start_anchor_pos);
	ClassDB::bind_method(D_METHOD("get_start_anchor_pos"), &AnimationPartData::get_start_anchor_pos);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "start_anchor_pos", PROPERTY_HINT_ENUM, "Center:0,Head:1,Feet:2"), "set_start_anchor_pos", "get_start_anchor_pos");

	BIND_FLOAT(start_offset_x_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(start_offset_x_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(start_offset_y_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(start_offset_y_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(start_scale_x_min, "0.0,2000.0,0.01");
	BIND_FLOAT(start_scale_x_max, "0.0,2000.0,0.01");
	BIND_FLOAT(start_scale_y_min, "0.0,2000.0,0.01");
	BIND_FLOAT(start_scale_y_max, "0.0,2000.0,0.01");
	BIND_FLOAT(start_rot_x, "-360.0,360.0,1.0");
	BIND_FLOAT(start_rot_y, "-360.0,360.0,1.0");
	BIND_FLOAT(start_rot_z, "-360.0,360.0,1.0");
	ClassDB::bind_method(D_METHOD("set_start_orient_to_move", "value"), &AnimationPartData::set_start_orient_to_move);
	ClassDB::bind_method(D_METHOD("get_start_orient_to_move"), &AnimationPartData::get_start_orient_to_move);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "start_orient_to_move"), "set_start_orient_to_move", "get_start_orient_to_move");

	ADD_GROUP("Mid Point", "");
	ClassDB::bind_method(D_METHOD("set_mid_enabled", "value"), &AnimationPartData::set_mid_enabled);
	ClassDB::bind_method(D_METHOD("get_mid_enabled"), &AnimationPartData::get_mid_enabled);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "mid_enabled"), "set_mid_enabled", "get_mid_enabled");
	BIND_FLOAT(mid_ratio, "0.01,0.99,0.01");

	ClassDB::bind_method(D_METHOD("set_mid_target_type", "value"), &AnimationPartData::set_mid_target_type);
	ClassDB::bind_method(D_METHOD("get_mid_target_type"), &AnimationPartData::get_mid_target_type);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "mid_target_type", PROPERTY_HINT_ENUM, "Actor:0,Target:1,ScreenCenter:2,SameAsStart:3"), "set_mid_target_type", "get_mid_target_type");

	ClassDB::bind_method(D_METHOD("set_mid_anchor_pos", "value"), &AnimationPartData::set_mid_anchor_pos);
	ClassDB::bind_method(D_METHOD("get_mid_anchor_pos"), &AnimationPartData::get_mid_anchor_pos);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "mid_anchor_pos", PROPERTY_HINT_ENUM, "Center:0,Head:1,Feet:2"), "set_mid_anchor_pos", "get_mid_anchor_pos");

	BIND_FLOAT(mid_offset_x_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(mid_offset_x_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(mid_offset_y_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(mid_offset_y_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(mid_scale_x_min, "0.0,2000.0,0.01");
	BIND_FLOAT(mid_scale_x_max, "0.0,2000.0,0.01");
	BIND_FLOAT(mid_scale_y_min, "0.0,2000.0,0.01");
	BIND_FLOAT(mid_scale_y_max, "0.0,2000.0,0.01");
	BIND_FLOAT(mid_rot_x, "-360.0,360.0,1.0");
	BIND_FLOAT(mid_rot_y, "-360.0,360.0,1.0");
	BIND_FLOAT(mid_rot_z, "-360.0,360.0,1.0");
	ClassDB::bind_method(D_METHOD("set_mid_orient_to_move", "value"), &AnimationPartData::set_mid_orient_to_move);
	ClassDB::bind_method(D_METHOD("get_mid_orient_to_move"), &AnimationPartData::get_mid_orient_to_move);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "mid_orient_to_move"), "set_mid_orient_to_move", "get_mid_orient_to_move");

	ADD_GROUP("End Point", "");
	ClassDB::bind_method(D_METHOD("set_end_target_type", "value"), &AnimationPartData::set_end_target_type);
	ClassDB::bind_method(D_METHOD("get_end_target_type"), &AnimationPartData::get_end_target_type);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "end_target_type", PROPERTY_HINT_ENUM, "Actor:0,Target:1,ScreenCenter:2,SameAsStart:3,SameAsMid:4"), "set_end_target_type", "get_end_target_type");

	ClassDB::bind_method(D_METHOD("set_end_anchor_pos", "value"), &AnimationPartData::set_end_anchor_pos);
	ClassDB::bind_method(D_METHOD("get_end_anchor_pos"), &AnimationPartData::get_end_anchor_pos);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "end_anchor_pos", PROPERTY_HINT_ENUM, "Center:0,Head:1,Feet:2"), "set_end_anchor_pos", "get_end_anchor_pos");

	BIND_FLOAT(end_offset_x_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(end_offset_x_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(end_offset_y_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(end_offset_y_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(end_scale_x_min, "0.0,2000.0,0.01");
	BIND_FLOAT(end_scale_x_max, "0.0,2000.0,0.01");
	BIND_FLOAT(end_scale_y_min, "0.0,2000.0,0.01");
	BIND_FLOAT(end_scale_y_max, "0.0,2000.0,0.01");
	BIND_FLOAT(end_rot_x, "-360.0,360.0,1.0");
	BIND_FLOAT(end_rot_y, "-360.0,360.0,1.0");
	BIND_FLOAT(end_rot_z, "-360.0,360.0,1.0");
	ClassDB::bind_method(D_METHOD("set_end_orient_to_move", "value"), &AnimationPartData::set_end_orient_to_move);
	ClassDB::bind_method(D_METHOD("get_end_orient_to_move"), &AnimationPartData::get_end_orient_to_move);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "end_orient_to_move"), "set_end_orient_to_move", "get_end_orient_to_move");

	ADD_GROUP("Curve & SE", "");
	BIND_FLOAT(curve_offset_x_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(curve_offset_x_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(curve_offset_y_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(curve_offset_y_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(curve_offset_2_x_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(curve_offset_2_x_max, "-9999.0,9999.0,1.0");
	BIND_FLOAT(curve_offset_2_y_min, "-9999.0,9999.0,1.0");
	BIND_FLOAT(curve_offset_2_y_max, "-9999.0,9999.0,1.0");

	const String se_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":AnimationSeEntry";
	ClassDB::bind_method(D_METHOD("set_se_entries", "entries"), &AnimationPartData::set_se_entries);
	ClassDB::bind_method(D_METHOD("get_se_entries"), &AnimationPartData::get_se_entries);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "se_entries", PROPERTY_HINT_ARRAY_TYPE, se_hint), "set_se_entries", "get_se_entries");

	ADD_GROUP("Chain On End", "");
	BIND_STR(on_end_part_id);
	ClassDB::bind_method(D_METHOD("set_end_lead_frames", "frames"), &AnimationPartData::set_end_lead_frames);
	ClassDB::bind_method(D_METHOD("get_end_lead_frames"), &AnimationPartData::get_end_lead_frames);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "end_lead_frames", PROPERTY_HINT_RANGE, "0,99999,1"), "set_end_lead_frames", "get_end_lead_frames");

	BIND_CONSTANT(ANIM_TARGET_ACTOR);
	BIND_CONSTANT(ANIM_TARGET_TARGET);
	BIND_CONSTANT(ANIM_TARGET_SCREEN_CENTER);
	BIND_CONSTANT(ANIM_TARGET_ALL_TARGETS);
	BIND_CONSTANT(ANIM_TARGET_SAME_AS_START);
	BIND_CONSTANT(ANIM_TARGET_SAME_AS_MID);

	BIND_CONSTANT(ANIM_ANCHOR_CENTER);
	BIND_CONSTANT(ANIM_ANCHOR_HEAD);
	BIND_CONSTANT(ANIM_ANCHOR_FEET);

#undef BIND_STR
#undef BIND_FLOAT
}

double AnimationPartData::roll_range_safe(double p_min, double p_max) {
	if (std::abs(p_max - p_min) <= 1e-9) {
		return p_min;
	}
	const double lo = std::min(p_min, p_max);
	const double hi = std::max(p_min, p_max);
	static thread_local std::mt19937 rng(std::random_device{}());
	std::uniform_real_distribution<double> dist(lo, hi);
	return dist(rng);
}

void AnimationPartData::set_part_id(const godot::String &p_id) { part_id = p_id.strip_edges(); }
godot::String AnimationPartData::get_part_id() const { return part_id; }
void AnimationPartData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String AnimationPartData::get_display_name() const { return display_name; }
void AnimationPartData::set_effect_file(const godot::String &p_file) { effect_file = p_file.strip_edges(); }
godot::String AnimationPartData::get_effect_file() const { return effect_file; }

void AnimationPartData::set_next_part_wait_frames(int32_t p_frames) { next_part_wait_frames = std::max(0, p_frames); }
int32_t AnimationPartData::get_next_part_wait_frames() const { return next_part_wait_frames; }

void AnimationPartData::set_start_target_type(int32_t p_v) { start_target_type = std::clamp(p_v, 0, 3); }
int32_t AnimationPartData::get_start_target_type() const { return start_target_type; }
void AnimationPartData::set_start_anchor_pos(int32_t p_v) { start_anchor_pos = std::clamp(p_v, 0, 2); }
int32_t AnimationPartData::get_start_anchor_pos() const { return start_anchor_pos; }
void AnimationPartData::set_start_offset_x_min(double p_v) { start_offset_x_min = p_v; }
double AnimationPartData::get_start_offset_x_min() const { return start_offset_x_min; }
void AnimationPartData::set_start_offset_x_max(double p_v) { start_offset_x_max = p_v; }
double AnimationPartData::get_start_offset_x_max() const { return start_offset_x_max; }
void AnimationPartData::set_start_offset_y_min(double p_v) { start_offset_y_min = p_v; }
double AnimationPartData::get_start_offset_y_min() const { return start_offset_y_min; }
void AnimationPartData::set_start_offset_y_max(double p_v) { start_offset_y_max = p_v; }
double AnimationPartData::get_start_offset_y_max() const { return start_offset_y_max; }
void AnimationPartData::set_start_scale_x_min(double p_v) { start_scale_x_min = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_start_scale_x_min() const { return start_scale_x_min; }
void AnimationPartData::set_start_scale_x_max(double p_v) { start_scale_x_max = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_start_scale_x_max() const { return start_scale_x_max; }
void AnimationPartData::set_start_scale_y_min(double p_v) { start_scale_y_min = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_start_scale_y_min() const { return start_scale_y_min; }
void AnimationPartData::set_start_scale_y_max(double p_v) { start_scale_y_max = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_start_scale_y_max() const { return start_scale_y_max; }
void AnimationPartData::set_start_rot_x(double p_v) { start_rot_x = p_v; }
double AnimationPartData::get_start_rot_x() const { return start_rot_x; }
void AnimationPartData::set_start_rot_y(double p_v) { start_rot_y = p_v; }
double AnimationPartData::get_start_rot_y() const { return start_rot_y; }
void AnimationPartData::set_start_rot_z(double p_v) { start_rot_z = p_v; }
double AnimationPartData::get_start_rot_z() const { return start_rot_z; }
void AnimationPartData::set_start_orient_to_move(bool p_v) { start_orient_to_move = p_v; }
bool AnimationPartData::get_start_orient_to_move() const { return start_orient_to_move; }

void AnimationPartData::set_mid_enabled(bool p_v) {
	mid_enabled = p_v;
	if (!mid_enabled && end_target_type == ANIM_TARGET_SAME_AS_MID) {
		end_target_type = ANIM_TARGET_SAME_AS_START;
	}
}
bool AnimationPartData::get_mid_enabled() const { return mid_enabled; }
void AnimationPartData::set_mid_ratio(double p_v) { mid_ratio = std::clamp(p_v, 0.01, 0.99); }
double AnimationPartData::get_mid_ratio() const { return mid_ratio; }
void AnimationPartData::set_mid_target_type(int32_t p_v) { mid_target_type = std::clamp(p_v, 0, 3); }
int32_t AnimationPartData::get_mid_target_type() const { return mid_target_type; }
void AnimationPartData::set_mid_anchor_pos(int32_t p_v) { mid_anchor_pos = std::clamp(p_v, 0, 2); }
int32_t AnimationPartData::get_mid_anchor_pos() const { return mid_anchor_pos; }
void AnimationPartData::set_mid_offset_x_min(double p_v) { mid_offset_x_min = p_v; }
double AnimationPartData::get_mid_offset_x_min() const { return mid_offset_x_min; }
void AnimationPartData::set_mid_offset_x_max(double p_v) { mid_offset_x_max = p_v; }
double AnimationPartData::get_mid_offset_x_max() const { return mid_offset_x_max; }
void AnimationPartData::set_mid_offset_y_min(double p_v) { mid_offset_y_min = p_v; }
double AnimationPartData::get_mid_offset_y_min() const { return mid_offset_y_min; }
void AnimationPartData::set_mid_offset_y_max(double p_v) { mid_offset_y_max = p_v; }
double AnimationPartData::get_mid_offset_y_max() const { return mid_offset_y_max; }
void AnimationPartData::set_mid_scale_x_min(double p_v) { mid_scale_x_min = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_mid_scale_x_min() const { return mid_scale_x_min; }
void AnimationPartData::set_mid_scale_x_max(double p_v) { mid_scale_x_max = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_mid_scale_x_max() const { return mid_scale_x_max; }
void AnimationPartData::set_mid_scale_y_min(double p_v) { mid_scale_y_min = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_mid_scale_y_min() const { return mid_scale_y_min; }
void AnimationPartData::set_mid_scale_y_max(double p_v) { mid_scale_y_max = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_mid_scale_y_max() const { return mid_scale_y_max; }
void AnimationPartData::set_mid_rot_x(double p_v) { mid_rot_x = p_v; }
double AnimationPartData::get_mid_rot_x() const { return mid_rot_x; }
void AnimationPartData::set_mid_rot_y(double p_v) { mid_rot_y = p_v; }
double AnimationPartData::get_mid_rot_y() const { return mid_rot_y; }
void AnimationPartData::set_mid_rot_z(double p_v) { mid_rot_z = p_v; }
double AnimationPartData::get_mid_rot_z() const { return mid_rot_z; }
void AnimationPartData::set_mid_orient_to_move(bool p_v) { mid_orient_to_move = p_v; }
bool AnimationPartData::get_mid_orient_to_move() const { return mid_orient_to_move; }

void AnimationPartData::set_end_target_type(int32_t p_v) { end_target_type = std::clamp(p_v, 0, 4); }
int32_t AnimationPartData::get_end_target_type() const { return end_target_type; }
void AnimationPartData::set_end_anchor_pos(int32_t p_v) { end_anchor_pos = std::clamp(p_v, 0, 2); }
int32_t AnimationPartData::get_end_anchor_pos() const { return end_anchor_pos; }
void AnimationPartData::set_end_offset_x_min(double p_v) { end_offset_x_min = p_v; }
double AnimationPartData::get_end_offset_x_min() const { return end_offset_x_min; }
void AnimationPartData::set_end_offset_x_max(double p_v) { end_offset_x_max = p_v; }
double AnimationPartData::get_end_offset_x_max() const { return end_offset_x_max; }
void AnimationPartData::set_end_offset_y_min(double p_v) { end_offset_y_min = p_v; }
double AnimationPartData::get_end_offset_y_min() const { return end_offset_y_min; }
void AnimationPartData::set_end_offset_y_max(double p_v) { end_offset_y_max = p_v; }
double AnimationPartData::get_end_offset_y_max() const { return end_offset_y_max; }
void AnimationPartData::set_end_scale_x_min(double p_v) { end_scale_x_min = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_end_scale_x_min() const { return end_scale_x_min; }
void AnimationPartData::set_end_scale_x_max(double p_v) { end_scale_x_max = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_end_scale_x_max() const { return end_scale_x_max; }
void AnimationPartData::set_end_scale_y_min(double p_v) { end_scale_y_min = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_end_scale_y_min() const { return end_scale_y_min; }
void AnimationPartData::set_end_scale_y_max(double p_v) { end_scale_y_max = std::clamp(p_v, 0.0, 2000.0); }
double AnimationPartData::get_end_scale_y_max() const { return end_scale_y_max; }
void AnimationPartData::set_end_rot_x(double p_v) { end_rot_x = p_v; }
double AnimationPartData::get_end_rot_x() const { return end_rot_x; }
void AnimationPartData::set_end_rot_y(double p_v) { end_rot_y = p_v; }
double AnimationPartData::get_end_rot_y() const { return end_rot_y; }
void AnimationPartData::set_end_rot_z(double p_v) { end_rot_z = p_v; }
double AnimationPartData::get_end_rot_z() const { return end_rot_z; }
void AnimationPartData::set_end_orient_to_move(bool p_v) { end_orient_to_move = p_v; }
bool AnimationPartData::get_end_orient_to_move() const { return end_orient_to_move; }

void AnimationPartData::set_curve_offset_x_min(double p_v) { curve_offset_x_min = p_v; }
double AnimationPartData::get_curve_offset_x_min() const { return curve_offset_x_min; }
void AnimationPartData::set_curve_offset_x_max(double p_v) { curve_offset_x_max = p_v; }
double AnimationPartData::get_curve_offset_x_max() const { return curve_offset_x_max; }
void AnimationPartData::set_curve_offset_y_min(double p_v) { curve_offset_y_min = p_v; }
double AnimationPartData::get_curve_offset_y_min() const { return curve_offset_y_min; }
void AnimationPartData::set_curve_offset_y_max(double p_v) { curve_offset_y_max = p_v; }
double AnimationPartData::get_curve_offset_y_max() const { return curve_offset_y_max; }
void AnimationPartData::set_curve_offset_2_x_min(double p_v) { curve_offset_2_x_min = p_v; }
double AnimationPartData::get_curve_offset_2_x_min() const { return curve_offset_2_x_min; }
void AnimationPartData::set_curve_offset_2_x_max(double p_v) { curve_offset_2_x_max = p_v; }
double AnimationPartData::get_curve_offset_2_x_max() const { return curve_offset_2_x_max; }
void AnimationPartData::set_curve_offset_2_y_min(double p_v) { curve_offset_2_y_min = p_v; }
double AnimationPartData::get_curve_offset_2_y_min() const { return curve_offset_2_y_min; }
void AnimationPartData::set_curve_offset_2_y_max(double p_v) { curve_offset_2_y_max = p_v; }
double AnimationPartData::get_curve_offset_2_y_max() const { return curve_offset_2_y_max; }

void AnimationPartData::set_se_entries(const godot::TypedArray<AnimationSeEntry> &p_entries) { se_entries = p_entries; }
godot::TypedArray<AnimationSeEntry> AnimationPartData::get_se_entries() const { return se_entries; }
void AnimationPartData::set_on_end_part_id(const godot::String &p_id) { on_end_part_id = p_id.strip_edges(); }
godot::String AnimationPartData::get_on_end_part_id() const { return on_end_part_id; }
void AnimationPartData::set_end_lead_frames(int32_t p_frames) { end_lead_frames = std::max(0, p_frames); }
int32_t AnimationPartData::get_end_lead_frames() const { return end_lead_frames; }

// ============================================================================
// AnimationPartDatabase
// ============================================================================

void AnimationPartDatabase::_bind_methods() {
	using namespace godot;

	const String part_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":AnimationPartData";
	ClassDB::bind_method(D_METHOD("set_parts", "parts"), &AnimationPartDatabase::set_parts);
	ClassDB::bind_method(D_METHOD("get_parts"), &AnimationPartDatabase::get_parts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "parts", PROPERTY_HINT_ARRAY_TYPE, part_hint), "set_parts", "get_parts");

	ClassDB::bind_method(D_METHOD("get_part_by_id", "part_id"), &AnimationPartDatabase::get_part_by_id);
}

void AnimationPartDatabase::set_parts(const godot::TypedArray<AnimationPartData> &p_parts) { parts = p_parts; }
godot::TypedArray<AnimationPartData> AnimationPartDatabase::get_parts() const { return parts; }

godot::Ref<AnimationPartData> AnimationPartDatabase::get_part_by_id(const godot::String &p_part_id) const {
	if (p_part_id.is_empty()) {
		return godot::Ref<AnimationPartData>();
	}
	for (int64_t i = 0; i < parts.size(); ++i) {
		const godot::Ref<AnimationPartData> part = parts[i];
		if (part.is_valid() && part->get_part_id() == p_part_id) {
			return part;
		}
	}
	return godot::Ref<AnimationPartData>();
}

// ============================================================================
// AnimationSetData
// ============================================================================

void AnimationSetData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_set_id", "set_id"), &AnimationSetData::set_set_id);
	ClassDB::bind_method(D_METHOD("get_set_id"), &AnimationSetData::get_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "set_id"), "set_set_id", "get_set_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "display_name"), &AnimationSetData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &AnimationSetData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_initial_part_ids", "ids"), &AnimationSetData::set_initial_part_ids);
	ClassDB::bind_method(D_METHOD("get_initial_part_ids"), &AnimationSetData::get_initial_part_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "initial_part_ids"), "set_initial_part_ids", "get_initial_part_ids");

	ClassDB::bind_method(D_METHOD("set_per_target_part_ids", "ids"), &AnimationSetData::set_per_target_part_ids);
	ClassDB::bind_method(D_METHOD("get_per_target_part_ids"), &AnimationSetData::get_per_target_part_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "per_target_part_ids"), "set_per_target_part_ids", "get_per_target_part_ids");

	ClassDB::bind_method(D_METHOD("set_next_set_wait_frames", "frames"), &AnimationSetData::set_next_set_wait_frames);
	ClassDB::bind_method(D_METHOD("get_next_set_wait_frames"), &AnimationSetData::get_next_set_wait_frames);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "next_set_wait_frames", PROPERTY_HINT_RANGE, "0,99999,1"), "set_next_set_wait_frames", "get_next_set_wait_frames");
}

void AnimationSetData::set_set_id(const godot::String &p_id) { set_id = p_id.strip_edges(); }
godot::String AnimationSetData::get_set_id() const { return set_id; }
void AnimationSetData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String AnimationSetData::get_display_name() const { return display_name; }
void AnimationSetData::set_initial_part_ids(const godot::PackedStringArray &p_ids) { initial_part_ids = p_ids; }
godot::PackedStringArray AnimationSetData::get_initial_part_ids() const { return initial_part_ids; }
void AnimationSetData::set_per_target_part_ids(const godot::PackedStringArray &p_ids) { per_target_part_ids = p_ids; }
godot::PackedStringArray AnimationSetData::get_per_target_part_ids() const { return per_target_part_ids; }
void AnimationSetData::set_next_set_wait_frames(int32_t p_frames) { next_set_wait_frames = std::max(0, p_frames); }
int32_t AnimationSetData::get_next_set_wait_frames() const { return next_set_wait_frames; }

// ============================================================================
// AnimationSetDatabase
// ============================================================================

void AnimationSetDatabase::_bind_methods() {
	using namespace godot;

	const String set_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":AnimationSetData";
	ClassDB::bind_method(D_METHOD("set_sets", "sets"), &AnimationSetDatabase::set_sets);
	ClassDB::bind_method(D_METHOD("get_sets"), &AnimationSetDatabase::get_sets);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "sets", PROPERTY_HINT_ARRAY_TYPE, set_hint), "set_sets", "get_sets");

	ClassDB::bind_method(D_METHOD("get_set_by_id", "set_id"), &AnimationSetDatabase::get_set_by_id);
}

void AnimationSetDatabase::set_sets(const godot::TypedArray<AnimationSetData> &p_sets) { sets = p_sets; }
godot::TypedArray<AnimationSetData> AnimationSetDatabase::get_sets() const { return sets; }

godot::Ref<AnimationSetData> AnimationSetDatabase::get_set_by_id(const godot::String &p_set_id) const {
	if (p_set_id.is_empty()) {
		return godot::Ref<AnimationSetData>();
	}
	for (int64_t i = 0; i < sets.size(); ++i) {
		const godot::Ref<AnimationSetData> s = sets[i];
		if (s.is_valid() && s->get_set_id() == p_set_id) {
			return s;
		}
	}
	return godot::Ref<AnimationSetData>();
}

} // namespace hrpg
