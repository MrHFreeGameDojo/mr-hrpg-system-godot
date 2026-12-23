#include "condition_database.h"

#include <algorithm>
#include <cmath>

#include <godot_cpp/variant/utility_functions.hpp>

#include "battler_state.h"

namespace hrpg {

namespace {

bool check_separated_int_condition(
		int32_t p_actual,
		bool p_min_enabled,
		int32_t p_min_val,
		bool p_max_enabled,
		int32_t p_max_val,
		bool p_mult_enabled,
		int32_t p_mult_val) {
	if (p_min_enabled && p_actual < p_min_val) {
		return false;
	}
	if (p_max_enabled && p_actual > p_max_val) {
		return false;
	}
	if (p_mult_enabled && (p_mult_val <= 0 || (p_actual % p_mult_val) != 0)) {
		return false;
	}
	return true;
}

bool check_separated_double_condition(
		double p_actual,
		bool p_min_enabled,
		double p_min_val,
		bool p_max_enabled,
		double p_max_val) {
	constexpr double EPS = 1e-6;
	if (p_min_enabled && (p_actual + EPS) < p_min_val) {
		return false;
	}
	if (p_max_enabled && (p_actual - EPS) > p_max_val) {
		return false;
	}
	return true;
}

} // namespace

// ============================================================================
// TagConditionData
// ============================================================================

void TagConditionData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_tag_condition_id", "id"), &TagConditionData::set_tag_condition_id);
	ClassDB::bind_method(D_METHOD("get_tag_condition_id"), &TagConditionData::get_tag_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "tag_condition_id"), "set_tag_condition_id", "get_tag_condition_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &TagConditionData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &TagConditionData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_success_tags", "tags"), &TagConditionData::set_success_tags);
	ClassDB::bind_method(D_METHOD("get_success_tags"), &TagConditionData::get_success_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "success_tags"), "set_success_tags", "get_success_tags");

	ClassDB::bind_method(D_METHOD("set_fail_tags", "tags"), &TagConditionData::set_fail_tags);
	ClassDB::bind_method(D_METHOD("get_fail_tags"), &TagConditionData::get_fail_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "fail_tags"), "set_fail_tags", "get_fail_tags");

	ClassDB::bind_method(D_METHOD("set_default_value", "value"), &TagConditionData::set_default_value);
	ClassDB::bind_method(D_METHOD("get_default_value"), &TagConditionData::get_default_value);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "default_value", PROPERTY_HINT_RANGE, "0,1,1"), "set_default_value", "get_default_value");

	ClassDB::bind_method(D_METHOD("set_on_success_next_id", "id"), &TagConditionData::set_on_success_next_id);
	ClassDB::bind_method(D_METHOD("get_on_success_next_id"), &TagConditionData::get_on_success_next_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "on_success_next_id"), "set_on_success_next_id", "get_on_success_next_id");

	ClassDB::bind_method(D_METHOD("set_on_fail_next_id", "id"), &TagConditionData::set_on_fail_next_id);
	ClassDB::bind_method(D_METHOD("get_on_fail_next_id"), &TagConditionData::get_on_fail_next_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "on_fail_next_id"), "set_on_fail_next_id", "get_on_fail_next_id");
}

void TagConditionData::set_tag_condition_id(const godot::String &p_id) { tag_condition_id = p_id; }
godot::String TagConditionData::get_tag_condition_id() const { return tag_condition_id; }
void TagConditionData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String TagConditionData::get_display_name() const { return display_name; }
void TagConditionData::set_success_tags(const godot::PackedStringArray &p_tags) { success_tags = p_tags; }
godot::PackedStringArray TagConditionData::get_success_tags() const { return success_tags; }
void TagConditionData::set_fail_tags(const godot::PackedStringArray &p_tags) { fail_tags = p_tags; }
godot::PackedStringArray TagConditionData::get_fail_tags() const { return fail_tags; }
void TagConditionData::set_default_value(int32_t p_val) { default_value = std::clamp(p_val, 0, 1); }
int32_t TagConditionData::get_default_value() const { return default_value; }
void TagConditionData::set_on_success_next_id(const godot::String &p_id) { on_success_next_id = p_id; }
godot::String TagConditionData::get_on_success_next_id() const { return on_success_next_id; }
void TagConditionData::set_on_fail_next_id(const godot::String &p_id) { on_fail_next_id = p_id; }
godot::String TagConditionData::get_on_fail_next_id() const { return on_fail_next_id; }

// ============================================================================
// TagConditionDatabase
// ============================================================================

void TagConditionDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_tag_conditions", "list"), &TagConditionDatabase::set_tag_conditions);
	ClassDB::bind_method(D_METHOD("get_tag_conditions"), &TagConditionDatabase::get_tag_conditions);
	const String arr_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":TagConditionData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "tag_conditions", PROPERTY_HINT_ARRAY_TYPE, arr_hint), "set_tag_conditions", "get_tag_conditions");

	ClassDB::bind_method(D_METHOD("get_tag_condition_by_id", "id"), &TagConditionDatabase::get_tag_condition_by_id);
	ClassDB::bind_method(D_METHOD("evaluate_tag_condition", "id", "target_tags"), &TagConditionDatabase::evaluate_tag_condition);
}

void TagConditionDatabase::set_tag_conditions(const godot::TypedArray<TagConditionData> &p_list) {
	tag_conditions = p_list;
}

godot::TypedArray<TagConditionData> TagConditionDatabase::get_tag_conditions() const {
	return tag_conditions;
}

godot::Ref<TagConditionData> TagConditionDatabase::get_tag_condition_by_id(const godot::String &p_id) const {
	if (p_id.is_empty()) {
		return godot::Ref<TagConditionData>();
	}
	for (int64_t i = 0; i < tag_conditions.size(); ++i) {
		const godot::Ref<TagConditionData> item = tag_conditions[i];
		if (item.is_valid() && item->get_tag_condition_id() == p_id) {
			return item;
		}
	}
	return godot::Ref<TagConditionData>();
}

bool TagConditionDatabase::evaluate_tag_condition(
		const godot::String &p_id,
		const godot::PackedStringArray &p_target_tags) const {
	if (p_id.is_empty()) {
		return true;
	}

	godot::String current_id = p_id;
	int32_t eval_count = 0;
	bool last_result = false;

	while (!current_id.is_empty()) {
		const godot::Ref<TagConditionData> cond = get_tag_condition_by_id(current_id);
		if (!cond.is_valid()) {
			return last_result;
		}

		++eval_count;

		// 判定式: 初期判定値(0 or 1) + 成功タグの合致数 - 失敗タグの合致数
		int32_t score = cond->get_default_value();
		const godot::PackedStringArray s_tags = cond->get_success_tags();
		for (int64_t i = 0; i < s_tags.size(); ++i) {
			const godot::String tag = s_tags[i];
			if (!tag.is_empty() && p_target_tags.has(tag)) {
				++score;
			}
		}
		const godot::PackedStringArray f_tags = cond->get_fail_tags();
		for (int64_t i = 0; i < f_tags.size(); ++i) {
			const godot::String tag = f_tags[i];
			if (!tag.is_empty() && p_target_tags.has(tag)) {
				--score;
			}
		}

		last_result = (score >= 1);
		const godot::String next_id = last_result ? cond->get_on_success_next_id() : cond->get_on_fail_next_id();

		// 無限ループ防止: 連続で100回判定したらエラーメッセージを出してそこで判定を終了させる
		if (eval_count >= MAX_CHAIN_DEPTH) {
			if (!next_id.is_empty()) {
				godot::UtilityFunctions::push_error(
						godot::String::utf8("[TagConditionDatabase] 汎用タグ判定が100回連続で実行されたため無限ループ防止により判定を強制終了しました (開始ID: ")
						+ p_id + godot::String::utf8(", 最終ID: ") + current_id + ")");
			}
			return last_result;
		}

		if (next_id.is_empty()) {
			return last_result;
		}
		current_id = next_id;
	}

	return last_result;
}

// ============================================================================
// ConditionData
// ============================================================================

void ConditionData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_condition_id", "id"), &ConditionData::set_condition_id);
	ClassDB::bind_method(D_METHOD("get_condition_id"), &ConditionData::get_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "condition_id"), "set_condition_id", "get_condition_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &ConditionData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &ConditionData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_tag_condition_ids", "ids"), &ConditionData::set_tag_condition_ids);
	ClassDB::bind_method(D_METHOD("get_tag_condition_ids"), &ConditionData::get_tag_condition_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "tag_condition_ids"), "set_tag_condition_ids", "get_tag_condition_ids");

#define BIND_COND_BOOL(name)                                                                \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &ConditionData::set_##name);      \
	ClassDB::bind_method(D_METHOD("get_" #name), &ConditionData::get_##name);               \
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, #name), "set_" #name, "get_" #name)

#define BIND_COND_INT(name, hint)                                                           \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &ConditionData::set_##name);      \
	ClassDB::bind_method(D_METHOD("get_" #name), &ConditionData::get_##name);               \
	ADD_PROPERTY(PropertyInfo(Variant::INT, #name, PROPERTY_HINT_RANGE, hint), "set_" #name, "get_" #name)

#define BIND_COND_FLOAT(name, hint)                                                         \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &ConditionData::set_##name);      \
	ClassDB::bind_method(D_METHOD("get_" #name), &ConditionData::get_##name);               \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, hint), "set_" #name, "get_" #name)

	ADD_GROUP("Level Conditions", "level_");
	BIND_COND_BOOL(level_min_enabled);
	BIND_COND_INT(level_min_value, "1,9999,1");
	BIND_COND_BOOL(level_max_enabled);
	BIND_COND_INT(level_max_value, "1,9999,1");
	BIND_COND_BOOL(level_multiple_enabled);
	BIND_COND_INT(level_multiple_value, "1,9999,1");

	ADD_GROUP("Turn Conditions", "turn_");
	BIND_COND_BOOL(turn_min_enabled);
	BIND_COND_INT(turn_min_value, "1,9999,1");
	BIND_COND_BOOL(turn_max_enabled);
	BIND_COND_INT(turn_max_value, "1,9999,1");
	BIND_COND_BOOL(turn_multiple_enabled);
	BIND_COND_INT(turn_multiple_value, "1,9999,1");

	ADD_GROUP("HP / MP / TP Conditions", "");
	BIND_COND_BOOL(hp_min_enabled);
	BIND_COND_INT(hp_min_value, "0,9999999,1");
	BIND_COND_BOOL(hp_max_enabled);
	BIND_COND_INT(hp_max_value, "0,9999999,1");

	BIND_COND_BOOL(mp_min_enabled);
	BIND_COND_INT(mp_min_value, "0,999999,1");
	BIND_COND_BOOL(mp_max_enabled);
	BIND_COND_INT(mp_max_value, "0,999999,1");

	BIND_COND_BOOL(tp_min_enabled);
	BIND_COND_FLOAT(tp_min_value, "0.0,9999.0,0.1");
	BIND_COND_BOOL(tp_max_enabled);
	BIND_COND_FLOAT(tp_max_value, "0.0,9999.0,0.1");

	// 旧比較モード互換プロパティ（既存 .tres のデシリアライズ互換のみ維持）
	ClassDB::bind_method(D_METHOD("set_level_compare_mode", "mode"), &ConditionData::set_level_compare_mode);
	ClassDB::bind_method(D_METHOD("get_level_compare_mode"), &ConditionData::get_level_compare_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "level_compare_mode", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_level_compare_mode", "get_level_compare_mode");

	ClassDB::bind_method(D_METHOD("set_level_value", "value"), &ConditionData::set_level_value);
	ClassDB::bind_method(D_METHOD("get_level_value"), &ConditionData::get_level_value);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "level_value", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_level_value", "get_level_value");

	ClassDB::bind_method(D_METHOD("set_turn_compare_mode", "mode"), &ConditionData::set_turn_compare_mode);
	ClassDB::bind_method(D_METHOD("get_turn_compare_mode"), &ConditionData::get_turn_compare_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "turn_compare_mode", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_turn_compare_mode", "get_turn_compare_mode");

	ClassDB::bind_method(D_METHOD("set_turn_value", "value"), &ConditionData::set_turn_value);
	ClassDB::bind_method(D_METHOD("get_turn_value"), &ConditionData::get_turn_value);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "turn_value", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_turn_value", "get_turn_value");

	ClassDB::bind_method(D_METHOD("set_hp_compare_mode", "mode"), &ConditionData::set_hp_compare_mode);
	ClassDB::bind_method(D_METHOD("get_hp_compare_mode"), &ConditionData::get_hp_compare_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "hp_compare_mode", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_hp_compare_mode", "get_hp_compare_mode");

	ClassDB::bind_method(D_METHOD("set_hp_value", "value"), &ConditionData::set_hp_value);
	ClassDB::bind_method(D_METHOD("get_hp_value"), &ConditionData::get_hp_value);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "hp_value", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_hp_value", "get_hp_value");

	ClassDB::bind_method(D_METHOD("set_mp_compare_mode", "mode"), &ConditionData::set_mp_compare_mode);
	ClassDB::bind_method(D_METHOD("get_mp_compare_mode"), &ConditionData::get_mp_compare_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "mp_compare_mode", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_mp_compare_mode", "get_mp_compare_mode");

	ClassDB::bind_method(D_METHOD("set_mp_value", "value"), &ConditionData::set_mp_value);
	ClassDB::bind_method(D_METHOD("get_mp_value"), &ConditionData::get_mp_value);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "mp_value", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_mp_value", "get_mp_value");

	ClassDB::bind_method(D_METHOD("set_tp_compare_mode", "mode"), &ConditionData::set_tp_compare_mode);
	ClassDB::bind_method(D_METHOD("get_tp_compare_mode"), &ConditionData::get_tp_compare_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "tp_compare_mode", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_tp_compare_mode", "get_tp_compare_mode");

	ClassDB::bind_method(D_METHOD("set_tp_value", "value"), &ConditionData::set_tp_value);
	ClassDB::bind_method(D_METHOD("get_tp_value"), &ConditionData::get_tp_value);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "tp_value", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_tp_value", "get_tp_value");

#undef BIND_COND_BOOL
#undef BIND_COND_INT
#undef BIND_COND_FLOAT

	ClassDB::bind_method(D_METHOD("set_required_status_ids", "ids"), &ConditionData::set_required_status_ids);
	ClassDB::bind_method(D_METHOD("get_required_status_ids"), &ConditionData::get_required_status_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "required_status_ids"), "set_required_status_ids", "get_required_status_ids");

	ClassDB::bind_method(D_METHOD("set_required_flag_ids", "ids"), &ConditionData::set_required_flag_ids);
	ClassDB::bind_method(D_METHOD("get_required_flag_ids"), &ConditionData::get_required_flag_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "required_flag_ids"), "set_required_flag_ids", "get_required_flag_ids");

	BIND_CONSTANT(COMPARE_MODE_NONE);
	BIND_CONSTANT(COMPARE_MODE_GTE);
	BIND_CONSTANT(COMPARE_MODE_LTE);
	BIND_CONSTANT(COMPARE_MODE_EQ);
	BIND_CONSTANT(COMPARE_MODE_MULTIPLE);
}

void ConditionData::set_condition_id(const godot::String &p_id) { condition_id = p_id; }
godot::String ConditionData::get_condition_id() const { return condition_id; }
void ConditionData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String ConditionData::get_display_name() const { return display_name; }
void ConditionData::set_tag_condition_ids(const godot::PackedStringArray &p_ids) { tag_condition_ids = p_ids; }
godot::PackedStringArray ConditionData::get_tag_condition_ids() const { return tag_condition_ids; }
void ConditionData::sync_legacy_level() {
	if (level_compare_mode == COMPARE_MODE_NONE) {
		return;
	}
	level_min_enabled = false;
	level_max_enabled = false;
	level_multiple_enabled = false;
	switch (level_compare_mode) {
		case COMPARE_MODE_GTE:
			level_min_enabled = true;
			level_min_value = level_value;
			break;
		case COMPARE_MODE_LTE:
			level_max_enabled = true;
			level_max_value = level_value;
			break;
		case COMPARE_MODE_EQ:
			level_min_enabled = true;
			level_min_value = level_value;
			level_max_enabled = true;
			level_max_value = level_value;
			break;
		case COMPARE_MODE_MULTIPLE:
			level_multiple_enabled = true;
			level_multiple_value = level_value;
			break;
		default:
			break;
	}
}

void ConditionData::sync_legacy_turn() {
	if (turn_compare_mode == COMPARE_MODE_NONE) {
		return;
	}
	turn_min_enabled = false;
	turn_max_enabled = false;
	turn_multiple_enabled = false;
	switch (turn_compare_mode) {
		case COMPARE_MODE_GTE:
			turn_min_enabled = true;
			turn_min_value = turn_value;
			break;
		case COMPARE_MODE_LTE:
			turn_max_enabled = true;
			turn_max_value = turn_value;
			break;
		case COMPARE_MODE_EQ:
			turn_min_enabled = true;
			turn_min_value = turn_value;
			turn_max_enabled = true;
			turn_max_value = turn_value;
			break;
		case COMPARE_MODE_MULTIPLE:
			turn_multiple_enabled = true;
			turn_multiple_value = turn_value;
			break;
		default:
			break;
	}
}

void ConditionData::sync_legacy_hp() {
	if (hp_compare_mode == COMPARE_MODE_NONE) {
		return;
	}
	hp_min_enabled = false;
	hp_max_enabled = false;
	switch (hp_compare_mode) {
		case COMPARE_MODE_GTE:
			hp_min_enabled = true;
			hp_min_value = hp_value;
			break;
		case COMPARE_MODE_LTE:
			hp_max_enabled = true;
			hp_max_value = hp_value;
			break;
		case COMPARE_MODE_EQ:
			hp_min_enabled = true;
			hp_min_value = hp_value;
			hp_max_enabled = true;
			hp_max_value = hp_value;
			break;
		default:
			break;
	}
}

void ConditionData::sync_legacy_mp() {
	if (mp_compare_mode == COMPARE_MODE_NONE) {
		return;
	}
	mp_min_enabled = false;
	mp_max_enabled = false;
	switch (mp_compare_mode) {
		case COMPARE_MODE_GTE:
			mp_min_enabled = true;
			mp_min_value = mp_value;
			break;
		case COMPARE_MODE_LTE:
			mp_max_enabled = true;
			mp_max_value = mp_value;
			break;
		case COMPARE_MODE_EQ:
			mp_min_enabled = true;
			mp_min_value = mp_value;
			mp_max_enabled = true;
			mp_max_value = mp_value;
			break;
		default:
			break;
	}
}

void ConditionData::sync_legacy_tp() {
	if (tp_compare_mode == COMPARE_MODE_NONE) {
		return;
	}
	tp_min_enabled = false;
	tp_max_enabled = false;
	switch (tp_compare_mode) {
		case COMPARE_MODE_GTE:
			tp_min_enabled = true;
			tp_min_value = tp_value;
			break;
		case COMPARE_MODE_LTE:
			tp_max_enabled = true;
			tp_max_value = tp_value;
			break;
		case COMPARE_MODE_EQ:
			tp_min_enabled = true;
			tp_min_value = tp_value;
			tp_max_enabled = true;
			tp_max_value = tp_value;
			break;
		default:
			break;
	}
}

void ConditionData::set_level_min_enabled(bool p_v) { level_min_enabled = p_v; level_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_level_min_enabled() const { return level_min_enabled; }
void ConditionData::set_level_min_value(int32_t p_val) { level_min_value = std::max(1, p_val); level_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_level_min_value() const { return level_min_value; }
void ConditionData::set_level_max_enabled(bool p_v) { level_max_enabled = p_v; level_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_level_max_enabled() const { return level_max_enabled; }
void ConditionData::set_level_max_value(int32_t p_val) { level_max_value = std::max(1, p_val); level_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_level_max_value() const { return level_max_value; }
void ConditionData::set_level_multiple_enabled(bool p_v) { level_multiple_enabled = p_v; level_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_level_multiple_enabled() const { return level_multiple_enabled; }
void ConditionData::set_level_multiple_value(int32_t p_val) { level_multiple_value = std::max(1, p_val); level_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_level_multiple_value() const { return level_multiple_value; }

void ConditionData::set_turn_min_enabled(bool p_v) { turn_min_enabled = p_v; turn_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_turn_min_enabled() const { return turn_min_enabled; }
void ConditionData::set_turn_min_value(int32_t p_val) { turn_min_value = std::max(1, p_val); turn_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_turn_min_value() const { return turn_min_value; }
void ConditionData::set_turn_max_enabled(bool p_v) { turn_max_enabled = p_v; turn_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_turn_max_enabled() const { return turn_max_enabled; }
void ConditionData::set_turn_max_value(int32_t p_val) { turn_max_value = std::max(1, p_val); turn_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_turn_max_value() const { return turn_max_value; }
void ConditionData::set_turn_multiple_enabled(bool p_v) { turn_multiple_enabled = p_v; turn_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_turn_multiple_enabled() const { return turn_multiple_enabled; }
void ConditionData::set_turn_multiple_value(int32_t p_val) { turn_multiple_value = std::max(1, p_val); turn_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_turn_multiple_value() const { return turn_multiple_value; }

void ConditionData::set_hp_min_enabled(bool p_v) { hp_min_enabled = p_v; hp_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_hp_min_enabled() const { return hp_min_enabled; }
void ConditionData::set_hp_min_value(int32_t p_val) { hp_min_value = std::max(0, p_val); hp_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_hp_min_value() const { return hp_min_value; }
void ConditionData::set_hp_max_enabled(bool p_v) { hp_max_enabled = p_v; hp_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_hp_max_enabled() const { return hp_max_enabled; }
void ConditionData::set_hp_max_value(int32_t p_val) { hp_max_value = std::max(0, p_val); hp_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_hp_max_value() const { return hp_max_value; }

void ConditionData::set_mp_min_enabled(bool p_v) { mp_min_enabled = p_v; mp_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_mp_min_enabled() const { return mp_min_enabled; }
void ConditionData::set_mp_min_value(int32_t p_val) { mp_min_value = std::max(0, p_val); mp_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_mp_min_value() const { return mp_min_value; }
void ConditionData::set_mp_max_enabled(bool p_v) { mp_max_enabled = p_v; mp_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_mp_max_enabled() const { return mp_max_enabled; }
void ConditionData::set_mp_max_value(int32_t p_val) { mp_max_value = std::max(0, p_val); mp_compare_mode = COMPARE_MODE_NONE; }
int32_t ConditionData::get_mp_max_value() const { return mp_max_value; }

void ConditionData::set_tp_min_enabled(bool p_v) { tp_min_enabled = p_v; tp_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_tp_min_enabled() const { return tp_min_enabled; }
void ConditionData::set_tp_min_value(double p_val) { tp_min_value = std::max(0.0, p_val); tp_compare_mode = COMPARE_MODE_NONE; }
double ConditionData::get_tp_min_value() const { return tp_min_value; }
void ConditionData::set_tp_max_enabled(bool p_v) { tp_max_enabled = p_v; tp_compare_mode = COMPARE_MODE_NONE; }
bool ConditionData::get_tp_max_enabled() const { return tp_max_enabled; }
void ConditionData::set_tp_max_value(double p_val) { tp_max_value = std::max(0.0, p_val); tp_compare_mode = COMPARE_MODE_NONE; }
double ConditionData::get_tp_max_value() const { return tp_max_value; }

void ConditionData::set_level_compare_mode(int32_t p_mode) { level_compare_mode = std::clamp(p_mode, 0, 4); sync_legacy_level(); }
int32_t ConditionData::get_level_compare_mode() const { return level_compare_mode; }
void ConditionData::set_level_value(int32_t p_val) { level_value = std::max(1, p_val); sync_legacy_level(); }
int32_t ConditionData::get_level_value() const { return level_value; }
void ConditionData::set_turn_compare_mode(int32_t p_mode) { turn_compare_mode = std::clamp(p_mode, 0, 4); sync_legacy_turn(); }
int32_t ConditionData::get_turn_compare_mode() const { return turn_compare_mode; }
void ConditionData::set_turn_value(int32_t p_val) { turn_value = std::max(1, p_val); sync_legacy_turn(); }
int32_t ConditionData::get_turn_value() const { return turn_value; }
void ConditionData::set_hp_compare_mode(int32_t p_mode) { hp_compare_mode = std::clamp(p_mode, 0, 3); sync_legacy_hp(); }
int32_t ConditionData::get_hp_compare_mode() const { return hp_compare_mode; }
void ConditionData::set_hp_value(int32_t p_val) { hp_value = std::max(0, p_val); sync_legacy_hp(); }
int32_t ConditionData::get_hp_value() const { return hp_value; }
void ConditionData::set_mp_compare_mode(int32_t p_mode) { mp_compare_mode = std::clamp(p_mode, 0, 3); sync_legacy_mp(); }
int32_t ConditionData::get_mp_compare_mode() const { return mp_compare_mode; }
void ConditionData::set_mp_value(int32_t p_val) { mp_value = std::max(0, p_val); sync_legacy_mp(); }
int32_t ConditionData::get_mp_value() const { return mp_value; }
void ConditionData::set_tp_compare_mode(int32_t p_mode) { tp_compare_mode = std::clamp(p_mode, 0, 3); sync_legacy_tp(); }
int32_t ConditionData::get_tp_compare_mode() const { return tp_compare_mode; }
void ConditionData::set_tp_value(double p_val) { tp_value = std::max(0.0, p_val); sync_legacy_tp(); }
double ConditionData::get_tp_value() const { return tp_value; }
void ConditionData::set_required_status_ids(const godot::PackedStringArray &p_ids) { required_status_ids = p_ids; }
godot::PackedStringArray ConditionData::get_required_status_ids() const { return required_status_ids; }
void ConditionData::set_required_flag_ids(const godot::PackedStringArray &p_ids) { required_flag_ids = p_ids; }
godot::PackedStringArray ConditionData::get_required_flag_ids() const { return required_flag_ids; }

// ============================================================================
// ConditionDatabase
// ============================================================================

void ConditionDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_conditions", "list"), &ConditionDatabase::set_conditions);
	ClassDB::bind_method(D_METHOD("get_conditions"), &ConditionDatabase::get_conditions);
	const String arr_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ConditionData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "conditions", PROPERTY_HINT_ARRAY_TYPE, arr_hint), "set_conditions", "get_conditions");

	ClassDB::bind_method(D_METHOD("get_condition_by_id", "id"), &ConditionDatabase::get_condition_by_id);
	ClassDB::bind_method(D_METHOD("set_runtime_flags", "flags"), &ConditionDatabase::set_runtime_flags);
	ClassDB::bind_method(D_METHOD("get_runtime_flags"), &ConditionDatabase::get_runtime_flags);
	ClassDB::bind_method(
			D_METHOD("evaluate_condition", "condition_id", "battler", "current_turn", "tag_db", "extra_tags"),
			&ConditionDatabase::evaluate_condition,
			DEFVAL(godot::PackedStringArray()));
	ClassDB::bind_static_method("ConditionDatabase", D_METHOD("get_always_on_condition_id"), &ConditionDatabase::get_always_on_condition_id);
}

void ConditionDatabase::set_conditions(const godot::TypedArray<ConditionData> &p_list) {
	conditions = p_list;
}

godot::TypedArray<ConditionData> ConditionDatabase::get_conditions() const {
	return conditions;
}

godot::Ref<ConditionData> ConditionDatabase::get_condition_by_id(const godot::String &p_id) const {
	if (p_id.is_empty()) {
		return godot::Ref<ConditionData>();
	}
	for (int64_t i = 0; i < conditions.size(); ++i) {
		const godot::Ref<ConditionData> item = conditions[i];
		if (item.is_valid() && item->get_condition_id() == p_id) {
			return item;
		}
	}
	return godot::Ref<ConditionData>();
}

void ConditionDatabase::set_runtime_flags(const godot::Dictionary &p_flags) {
	runtime_flags = p_flags;
}

godot::Dictionary ConditionDatabase::get_runtime_flags() const {
	return runtime_flags;
}

bool ConditionDatabase::evaluate_condition(
		const godot::String &p_condition_id,
		const godot::Ref<BattlerState> &p_battler,
		int32_t p_current_turn,
		const godot::Ref<TagConditionDatabase> &p_tag_db,
		const godot::PackedStringArray &p_extra_tags) const {
	return evaluate_condition_raw(p_condition_id, p_battler.ptr(), p_current_turn, p_tag_db, p_extra_tags, nullptr);
}

bool ConditionDatabase::evaluate_condition_raw(
		const godot::String &p_condition_id,
		const BattlerState *p_battler,
		int32_t p_current_turn,
		const godot::Ref<TagConditionDatabase> &p_tag_db,
		const godot::PackedStringArray &p_extra_tags,
		const godot::Dictionary *p_flags_override) const {
	if (p_condition_id.is_empty()) {
		return true;
	}
	const godot::Ref<ConditionData> cond = get_condition_by_id(p_condition_id);
	if (!cond.is_valid() || p_battler == nullptr) {
		return false;
	}

	// 1. レベル比較（指定値以上・指定値以下・指定値の倍数を同時判定）
	if (!check_separated_int_condition(
				p_battler->get_level(),
				cond->get_level_min_enabled(),
				cond->get_level_min_value(),
				cond->get_level_max_enabled(),
				cond->get_level_max_value(),
				cond->get_level_multiple_enabled(),
				cond->get_level_multiple_value())) {
		return false;
	}
	// 2. 現在ターン比較（指定値以上・指定値以下・指定値の倍数を同時判定）
	if (!check_separated_int_condition(
				p_current_turn,
				cond->get_turn_min_enabled(),
				cond->get_turn_min_value(),
				cond->get_turn_max_enabled(),
				cond->get_turn_max_value(),
				cond->get_turn_multiple_enabled(),
				cond->get_turn_multiple_value())) {
		return false;
	}
	// 3. HP / MP / TP 比較（指定値以上・指定値以下を同時判定）
	if (!check_separated_int_condition(
				p_battler->get_current_hp(),
				cond->get_hp_min_enabled(),
				cond->get_hp_min_value(),
				cond->get_hp_max_enabled(),
				cond->get_hp_max_value(),
				false,
				1)) {
		return false;
	}
	if (!check_separated_int_condition(
				p_battler->get_current_mp(),
				cond->get_mp_min_enabled(),
				cond->get_mp_min_value(),
				cond->get_mp_max_enabled(),
				cond->get_mp_max_value(),
				false,
				1)) {
		return false;
	}
	if (!check_separated_double_condition(
				p_battler->get_current_tp(),
				cond->get_tp_min_enabled(),
				cond->get_tp_min_value(),
				cond->get_tp_max_enabled(),
				cond->get_tp_max_value())) {
		return false;
	}

	// 4. 状態異常（かかっているかどうか判定・複数すべて成立）
	const godot::PackedStringArray req_statuses = cond->get_required_status_ids();
	for (int64_t i = 0; i < req_statuses.size(); ++i) {
		const godot::String sid = req_statuses[i];
		if (!sid.is_empty() && !p_battler->has_status_effect(sid)) {
			return false;
		}
	}

	// 5. フラグ条件（複数設定可：すべてONで合致）
	const godot::PackedStringArray req_flags = cond->get_required_flag_ids();
	if (!req_flags.is_empty()) {
		const godot::Dictionary &active_flags = (p_flags_override != nullptr) ? *p_flags_override : runtime_flags;
		for (int64_t i = 0; i < req_flags.size(); ++i) {
			const godot::String fid = req_flags[i];
			if (fid.is_empty()) {
				continue;
			}
			if (!active_flags.has(fid) || !static_cast<bool>(active_flags[fid])) {
				return false;
			}
		}
	}

	// 6. 汎用タグ判定（複数設定可：すべて成功で合致）
	const godot::PackedStringArray tag_cond_ids = cond->get_tag_condition_ids();
	if (!tag_cond_ids.is_empty()) {
		if (!p_tag_db.is_valid()) {
			return false;
		}
		// バトラーの有効スキルタグ + 追加タグを合成
		godot::PackedStringArray combined_tags = p_battler->get_effective_skill_tags();
		for (int64_t i = 0; i < p_extra_tags.size(); ++i) {
			if (!p_extra_tags[i].is_empty() && !combined_tags.has(p_extra_tags[i])) {
				combined_tags.push_back(p_extra_tags[i]);
			}
		}
		for (int64_t i = 0; i < tag_cond_ids.size(); ++i) {
			const godot::String tid = tag_cond_ids[i];
			if (!tid.is_empty() && !p_tag_db->evaluate_tag_condition(tid, combined_tags)) {
				return false;
			}
		}
	}

	return true;
}

godot::String ConditionDatabase::get_always_on_condition_id() {
	return godot::String(CONDITION_ID_ALWAYS_ON);
}

} // namespace hrpg
