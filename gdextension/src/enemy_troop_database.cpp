#include "enemy_troop_database.h"

#include <algorithm>
#include <random>
#include <vector>

namespace hrpg {

// ============================================================================
// EnemyTroopRandomEntry
// ============================================================================

void EnemyTroopRandomEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_enemy_id", "enemy_id"), &EnemyTroopRandomEntry::set_enemy_id);
	ClassDB::bind_method(D_METHOD("get_enemy_id"), &EnemyTroopRandomEntry::get_enemy_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "enemy_id"), "set_enemy_id", "get_enemy_id");

	ClassDB::bind_method(D_METHOD("set_weight", "weight"), &EnemyTroopRandomEntry::set_weight);
	ClassDB::bind_method(D_METHOD("get_weight"), &EnemyTroopRandomEntry::get_weight);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "weight", PROPERTY_HINT_RANGE, "0.0,999999.0,0.01"),
			"set_weight",
			"get_weight");
}

void EnemyTroopRandomEntry::set_enemy_id(const godot::String &p_id) { enemy_id = p_id; }
godot::String EnemyTroopRandomEntry::get_enemy_id() const { return enemy_id; }

void EnemyTroopRandomEntry::set_weight(double p_weight) {
	weight = std::max(0.0, p_weight);
}
double EnemyTroopRandomEntry::get_weight() const { return weight; }

// ============================================================================
// EnemyTroopData
// ============================================================================

void EnemyTroopData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_random_group_token", "group_index"), &EnemyTroopData::get_random_group_token);
	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_random_group_index_from_token", "token"), &EnemyTroopData::get_random_group_index_from_token);
	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_random_group_display_name", "group_index"), &EnemyTroopData::get_random_group_display_name);

	ClassDB::bind_method(D_METHOD("set_troop_id", "id"), &EnemyTroopData::set_troop_id);
	ClassDB::bind_method(D_METHOD("get_troop_id"), &EnemyTroopData::get_troop_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "troop_id"), "set_troop_id", "get_troop_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &EnemyTroopData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &EnemyTroopData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_enemy_ids", "enemy_ids"), &EnemyTroopData::set_enemy_ids);
	ClassDB::bind_method(D_METHOD("get_enemy_ids"), &EnemyTroopData::get_enemy_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "enemy_ids"), "set_enemy_ids", "get_enemy_ids");

	ClassDB::bind_method(D_METHOD("set_enemy_spawn_rates", "rates"), &EnemyTroopData::set_enemy_spawn_rates);
	ClassDB::bind_method(D_METHOD("get_enemy_spawn_rates"), &EnemyTroopData::get_enemy_spawn_rates);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "enemy_spawn_rates"), "set_enemy_spawn_rates", "get_enemy_spawn_rates");

	ClassDB::bind_method(D_METHOD("set_enemy_spawn_rate", "index", "rate"), &EnemyTroopData::set_enemy_spawn_rate);
	ClassDB::bind_method(D_METHOD("get_enemy_spawn_rate", "index"), &EnemyTroopData::get_enemy_spawn_rate);

	ClassDB::bind_method(D_METHOD("set_enemy_x_positions", "xs"), &EnemyTroopData::set_enemy_x_positions);
	ClassDB::bind_method(D_METHOD("get_enemy_x_positions"), &EnemyTroopData::get_enemy_x_positions);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "enemy_x_positions"), "set_enemy_x_positions", "get_enemy_x_positions");

	ClassDB::bind_method(D_METHOD("set_enemy_y_positions", "ys"), &EnemyTroopData::set_enemy_y_positions);
	ClassDB::bind_method(D_METHOD("get_enemy_y_positions"), &EnemyTroopData::get_enemy_y_positions);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "enemy_y_positions"), "set_enemy_y_positions", "get_enemy_y_positions");

	ClassDB::bind_method(D_METHOD("set_enemy_position", "index", "x", "y"), &EnemyTroopData::set_enemy_position);
	ClassDB::bind_method(D_METHOD("set_enemy_x", "index", "x"), &EnemyTroopData::set_enemy_x);
	ClassDB::bind_method(D_METHOD("set_enemy_y", "index", "y"), &EnemyTroopData::set_enemy_y);
	ClassDB::bind_method(D_METHOD("get_enemy_x", "index"), &EnemyTroopData::get_enemy_x);
	ClassDB::bind_method(D_METHOD("get_enemy_y", "index"), &EnemyTroopData::get_enemy_y);
	ClassDB::bind_method(D_METHOD("get_enemy_position", "index"), &EnemyTroopData::get_enemy_position);
	ClassDB::bind_method(D_METHOD("has_custom_enemy_position", "index"), &EnemyTroopData::has_custom_enemy_position);

	ClassDB::bind_method(D_METHOD("set_max_enemy_count", "count"), &EnemyTroopData::set_max_enemy_count);
	ClassDB::bind_method(D_METHOD("get_max_enemy_count"), &EnemyTroopData::get_max_enemy_count);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "max_enemy_count", PROPERTY_HINT_RANGE, "1,10,1"),
			"set_max_enemy_count",
			"get_max_enemy_count");

	ClassDB::bind_method(D_METHOD("set_escape_success_rate", "rate"), &EnemyTroopData::set_escape_success_rate);
	ClassDB::bind_method(D_METHOD("get_escape_success_rate"), &EnemyTroopData::get_escape_success_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "escape_success_rate", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"),
			"set_escape_success_rate",
			"get_escape_success_rate");

	ClassDB::bind_method(D_METHOD("set_escape_affected_by_enemy_level", "affected"), &EnemyTroopData::set_escape_affected_by_enemy_level);
	ClassDB::bind_method(D_METHOD("get_escape_affected_by_enemy_level"), &EnemyTroopData::get_escape_affected_by_enemy_level);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "escape_affected_by_enemy_level"),
			"set_escape_affected_by_enemy_level",
			"get_escape_affected_by_enemy_level");

	ClassDB::bind_method(D_METHOD("calculate_escape_rate", "party_avg_level", "enemy_avg_level"), &EnemyTroopData::calculate_escape_rate);

	ClassDB::bind_method(D_METHOD("set_random_group_1", "entries"), &EnemyTroopData::set_random_group_1);
	ClassDB::bind_method(D_METHOD("get_random_group_1"), &EnemyTroopData::get_random_group_1);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "random_group_1", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopRandomEntry"),
			"set_random_group_1",
			"get_random_group_1");

	ClassDB::bind_method(D_METHOD("set_random_group_2", "entries"), &EnemyTroopData::set_random_group_2);
	ClassDB::bind_method(D_METHOD("get_random_group_2"), &EnemyTroopData::get_random_group_2);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "random_group_2", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopRandomEntry"),
			"set_random_group_2",
			"get_random_group_2");

	ClassDB::bind_method(D_METHOD("set_random_group_3", "entries"), &EnemyTroopData::set_random_group_3);
	ClassDB::bind_method(D_METHOD("get_random_group_3"), &EnemyTroopData::get_random_group_3);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "random_group_3", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopRandomEntry"),
			"set_random_group_3",
			"get_random_group_3");

	ClassDB::bind_method(D_METHOD("get_random_group_entries", "group_index"), &EnemyTroopData::get_random_group_entries);
	ClassDB::bind_method(D_METHOD("roll_random_group_enemy_id", "group_index"), &EnemyTroopData::roll_random_group_enemy_id);
	ClassDB::bind_method(D_METHOD("get_initial_spawn_enemy_ids"), &EnemyTroopData::get_initial_spawn_enemy_ids);
	ClassDB::bind_method(D_METHOD("roll_initial_spawn_enemy_ids"), &EnemyTroopData::roll_initial_spawn_enemy_ids);
	ClassDB::bind_method(D_METHOD("roll_initial_spawn_slots"), &EnemyTroopData::roll_initial_spawn_slots);

	BIND_CONSTANT(MAX_TROOP_ENEMIES);
}

godot::String EnemyTroopData::get_random_group_token(int32_t p_group_index) {
	switch (p_group_index) {
		case 1:
			return godot::String(RANDOM_GROUP_1_TOKEN);
		case 2:
			return godot::String(RANDOM_GROUP_2_TOKEN);
		case 3:
			return godot::String(RANDOM_GROUP_3_TOKEN);
		default:
			return godot::String();
	}
}

int32_t EnemyTroopData::get_random_group_index_from_token(const godot::String &p_token) {
	const godot::String trimmed = p_token.strip_edges();
	if (trimmed == RANDOM_GROUP_1_TOKEN) {
		return 1;
	}
	if (trimmed == RANDOM_GROUP_2_TOKEN) {
		return 2;
	}
	if (trimmed == RANDOM_GROUP_3_TOKEN) {
		return 3;
	}
	return 0;
}

godot::String EnemyTroopData::get_random_group_display_name(int32_t p_group_index) {
	switch (p_group_index) {
		case 1:
			return godot::String::utf8("ランダムグループ1");
		case 2:
			return godot::String::utf8("ランダムグループ2");
		case 3:
			return godot::String::utf8("ランダムグループ3");
		default:
			return godot::String();
	}
}

void EnemyTroopData::set_troop_id(const godot::String &p_id) { troop_id = p_id; }
godot::String EnemyTroopData::get_troop_id() const { return troop_id; }

void EnemyTroopData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String EnemyTroopData::get_display_name() const { return display_name; }

void EnemyTroopData::set_enemy_ids(const godot::PackedStringArray &p_ids) {
	godot::PackedStringArray clamped;
	const int64_t limit = std::min<int64_t>(p_ids.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(p_ids[i]);
	}
	enemy_ids = clamped;
}

godot::PackedStringArray EnemyTroopData::get_enemy_ids() const { return enemy_ids; }

void EnemyTroopData::set_enemy_spawn_rates(const godot::PackedFloat64Array &p_rates) {
	godot::PackedFloat64Array clamped;
	const int64_t limit = std::min<int64_t>(p_rates.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_rates[i], 0.0, 1.0));
	}
	enemy_spawn_rates = clamped;
}

godot::PackedFloat64Array EnemyTroopData::get_enemy_spawn_rates() const { return enemy_spawn_rates; }

void EnemyTroopData::set_enemy_spawn_rate(int32_t p_index, double p_rate) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_spawn_rates.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_spawn_rates.size() < target_size) {
		enemy_spawn_rates.push_back(1.0);
	}
	enemy_spawn_rates.set(p_index, std::clamp(p_rate, 0.0, 1.0));
}

double EnemyTroopData::get_enemy_spawn_rate(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_spawn_rates.size()) {
		return 1.0;
	}
	return std::clamp(enemy_spawn_rates[p_index], 0.0, 1.0);
}

void EnemyTroopData::set_enemy_x_positions(const godot::PackedFloat64Array &p_xs) {
	godot::PackedFloat64Array clamped;
	const int64_t limit = std::min<int64_t>(p_xs.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_xs[i], 0.0, 9999.0));
	}
	enemy_x_positions = clamped;
}

godot::PackedFloat64Array EnemyTroopData::get_enemy_x_positions() const { return enemy_x_positions; }

void EnemyTroopData::set_enemy_y_positions(const godot::PackedFloat64Array &p_ys) {
	godot::PackedFloat64Array clamped;
	const int64_t limit = std::min<int64_t>(p_ys.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_ys[i], 0.0, 9999.0));
	}
	enemy_y_positions = clamped;
}

godot::PackedFloat64Array EnemyTroopData::get_enemy_y_positions() const { return enemy_y_positions; }

void EnemyTroopData::set_enemy_position(int32_t p_index, double p_x, double p_y) {
	set_enemy_x(p_index, p_x);
	set_enemy_y(p_index, p_y);
}

void EnemyTroopData::set_enemy_x(int32_t p_index, double p_x) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_x_positions.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_x_positions.size() < target_size) {
		enemy_x_positions.push_back(0.0);
	}
	enemy_x_positions.set(p_index, std::clamp(p_x, 0.0, 9999.0));
}

void EnemyTroopData::set_enemy_y(int32_t p_index, double p_y) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_y_positions.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_y_positions.size() < target_size) {
		enemy_y_positions.push_back(0.0);
	}
	enemy_y_positions.set(p_index, std::clamp(p_y, 0.0, 9999.0));
}

double EnemyTroopData::get_enemy_x(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_x_positions.size()) {
		return 0.0;
	}
	return enemy_x_positions[p_index];
}

double EnemyTroopData::get_enemy_y(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_y_positions.size()) {
		return 0.0;
	}
	return enemy_y_positions[p_index];
}

godot::Vector2 EnemyTroopData::get_enemy_position(int32_t p_index) const {
	return godot::Vector2(static_cast<float>(get_enemy_x(p_index)), static_cast<float>(get_enemy_y(p_index)));
}

bool EnemyTroopData::has_custom_enemy_position(int32_t p_index) const {
	const double x = get_enemy_x(p_index);
	const double y = get_enemy_y(p_index);
	return (x != 0.0 || y != 0.0);
}

void EnemyTroopData::set_max_enemy_count(int32_t p_count) {
	max_enemy_count = std::clamp(p_count, 1, MAX_TROOP_ENEMIES);
}

int32_t EnemyTroopData::get_max_enemy_count() const { return max_enemy_count; }

void EnemyTroopData::set_escape_success_rate(double p_rate) {
	escape_success_rate = std::clamp(p_rate, 0.0, 1.0);
}

double EnemyTroopData::get_escape_success_rate() const { return escape_success_rate; }

void EnemyTroopData::set_escape_affected_by_enemy_level(bool p_affected) {
	escape_affected_by_enemy_level = p_affected;
}

bool EnemyTroopData::get_escape_affected_by_enemy_level() const { return escape_affected_by_enemy_level; }

double EnemyTroopData::calculate_escape_rate(double p_party_avg_level, double p_enemy_avg_level) const {
	const double base_rate = std::clamp(escape_success_rate, 0.0, 1.0);
	if (!escape_affected_by_enemy_level) {
		return base_rate;
	}
	if (p_enemy_avg_level <= 0.0) {
		return base_rate;
	}
	const double safe_party_avg = std::max(0.0, p_party_avg_level);
	return std::clamp(base_rate * (safe_party_avg / p_enemy_avg_level), 0.0, 1.0);
}

void EnemyTroopData::set_random_group_1(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries) {
	random_group_1 = p_entries;
}
godot::TypedArray<EnemyTroopRandomEntry> EnemyTroopData::get_random_group_1() const { return random_group_1; }

void EnemyTroopData::set_random_group_2(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries) {
	random_group_2 = p_entries;
}
godot::TypedArray<EnemyTroopRandomEntry> EnemyTroopData::get_random_group_2() const { return random_group_2; }

void EnemyTroopData::set_random_group_3(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries) {
	random_group_3 = p_entries;
}
godot::TypedArray<EnemyTroopRandomEntry> EnemyTroopData::get_random_group_3() const { return random_group_3; }

godot::TypedArray<EnemyTroopRandomEntry> EnemyTroopData::get_random_group_entries(int32_t p_group_index) const {
	switch (p_group_index) {
		case 1:
			return random_group_1;
		case 2:
			return random_group_2;
		case 3:
			return random_group_3;
		default:
			return godot::TypedArray<EnemyTroopRandomEntry>();
	}
}

godot::String EnemyTroopData::roll_random_group_enemy_id(int32_t p_group_index) const {
	const godot::TypedArray<EnemyTroopRandomEntry> entries = get_random_group_entries(p_group_index);
	struct WeightedCandidate {
		godot::String enemy_id;
		double weight;
	};
	std::vector<WeightedCandidate> candidates;
	double total_weight = 0.0;
	for (int64_t i = 0; i < entries.size(); ++i) {
		const godot::Ref<EnemyTroopRandomEntry> entry = entries[i];
		if (!entry.is_valid()) {
			continue;
		}
		const godot::String eid = entry->get_enemy_id().strip_edges();
		const double w = entry->get_weight();
		if (!eid.is_empty() && w > 0.0) {
			candidates.push_back({ eid, w });
			total_weight += w;
		}
	}
	if (candidates.empty() || total_weight <= 0.0) {
		return godot::String();
	}

	std::random_device rd;
	std::mt19937 rng(rd());
	std::uniform_real_distribution<double> dist(0.0, total_weight);
	double pick = dist(rng);
	for (const auto &c : candidates) {
		pick -= c.weight;
		if (pick <= 0.0) {
			return c.enemy_id;
		}
	}
	return candidates.back().enemy_id;
}

godot::PackedStringArray EnemyTroopData::get_initial_spawn_enemy_ids() const {
	godot::PackedStringArray out;
	const int64_t cap = std::min<int64_t>(std::clamp(max_enemy_count, 1, MAX_TROOP_ENEMIES), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < enemy_ids.size() && out.size() < cap; ++i) {
		godot::String eid = enemy_ids[i].strip_edges();
		const int32_t grp_idx = get_random_group_index_from_token(eid);
		if (grp_idx >= 1 && grp_idx <= 3) {
			const godot::TypedArray<EnemyTroopRandomEntry> grp_entries = get_random_group_entries(grp_idx);
			godot::String resolved;
			for (int64_t gi = 0; gi < grp_entries.size(); ++gi) {
				const godot::Ref<EnemyTroopRandomEntry> entry = grp_entries[gi];
				if (entry.is_valid() && !entry->get_enemy_id().strip_edges().is_empty() && entry->get_weight() > 0.0) {
					resolved = entry->get_enemy_id().strip_edges();
					break;
				}
			}
			eid = resolved;
		}
		if (!eid.is_empty()) {
			out.push_back(eid);
		}
	}
	return out;
}

godot::PackedStringArray EnemyTroopData::roll_initial_spawn_enemy_ids() const {
	godot::PackedStringArray out;
	const godot::TypedArray<godot::Dictionary> slots = roll_initial_spawn_slots();
	for (int64_t i = 0; i < slots.size(); ++i) {
		const godot::Dictionary entry = slots[i];
		const godot::String eid = godot::String(entry.get("enemy_id", ""));
		if (!eid.is_empty()) {
			out.push_back(eid);
		}
	}
	return out;
}

godot::TypedArray<godot::Dictionary> EnemyTroopData::roll_initial_spawn_slots() const {
	godot::TypedArray<godot::Dictionary> out;
	const int64_t cap = std::min<int64_t>(std::clamp(max_enemy_count, 1, MAX_TROOP_ENEMIES), MAX_TROOP_ENEMIES);
	std::random_device rd;
	std::mt19937 rng(rd());
	std::uniform_real_distribution<double> dist(0.0, 1.0);

	struct Candidate {
		int32_t slot_index;
		godot::String id;
		double rate;
	};
	std::vector<Candidate> valid_candidates;
	double positive_weight_sum = 0.0;

	for (int64_t i = 0; i < enemy_ids.size() && out.size() < cap; ++i) {
		godot::String eid = enemy_ids[i].strip_edges();
		const int32_t grp_idx = get_random_group_index_from_token(eid);
		if (grp_idx >= 1 && grp_idx <= 3) {
			eid = roll_random_group_enemy_id(grp_idx);
		}
		if (eid.is_empty()) {
			continue;
		}
		const double rate = get_enemy_spawn_rate(static_cast<int32_t>(i));
		valid_candidates.push_back({ static_cast<int32_t>(i), eid, rate });
		if (rate > 0.0) {
			positive_weight_sum += rate;
		}
		if (rate >= 1.0 || (rate > 0.0 && dist(rng) < rate)) {
			godot::Dictionary d;
			d["slot_index"] = static_cast<int32_t>(i);
			d["enemy_id"] = eid;
			out.push_back(d);
		}
	}

	// 全員が抽選漏れした場合も、戦闘開始不能を防ぐため1体は保証出現させる
	if (out.is_empty() && !valid_candidates.empty() && cap > 0) {
		if (positive_weight_sum > 0.0) {
			std::uniform_real_distribution<double> wdist(0.0, positive_weight_sum);
			double pick = wdist(rng);
			for (const auto &c : valid_candidates) {
				if (c.rate <= 0.0) {
					continue;
				}
				pick -= c.rate;
				if (pick <= 0.0) {
					godot::Dictionary d;
					d["slot_index"] = c.slot_index;
					d["enemy_id"] = c.id;
					out.push_back(d);
					break;
				}
			}
			if (out.is_empty()) {
				for (const auto &c : valid_candidates) {
					if (c.rate > 0.0) {
						godot::Dictionary d;
						d["slot_index"] = c.slot_index;
						d["enemy_id"] = c.id;
						out.push_back(d);
						break;
					}
				}
			}
		} else {
			godot::Dictionary d;
			d["slot_index"] = valid_candidates[0].slot_index;
			d["enemy_id"] = valid_candidates[0].id;
			out.push_back(d);
		}
	}
	return out;
}

// ============================================================================
// EnemyTroopDatabase
// ============================================================================

void EnemyTroopDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_troops", "troops"), &EnemyTroopDatabase::set_troops);
	ClassDB::bind_method(D_METHOD("get_troops"), &EnemyTroopDatabase::get_troops);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "troops", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopData"),
			"set_troops",
			"get_troops");

	ClassDB::bind_method(D_METHOD("get_troop_by_id", "troop_id"), &EnemyTroopDatabase::get_troop_by_id);
	ClassDB::bind_method(D_METHOD("get_troop_display_name", "troop_id"), &EnemyTroopDatabase::get_troop_display_name);
}

void EnemyTroopDatabase::set_troops(const godot::TypedArray<EnemyTroopData> &p_troops) { troops = p_troops; }
godot::TypedArray<EnemyTroopData> EnemyTroopDatabase::get_troops() const { return troops; }

godot::Ref<EnemyTroopData> EnemyTroopDatabase::get_troop_by_id(const godot::String &p_troop_id) const {
	for (int64_t i = 0; i < troops.size(); ++i) {
		const godot::Ref<EnemyTroopData> troop = troops[i];
		if (troop.is_valid() && troop->get_troop_id() == p_troop_id) {
			return troop;
		}
	}
	return godot::Ref<EnemyTroopData>();
}

godot::String EnemyTroopDatabase::get_troop_display_name(const godot::String &p_troop_id) const {
	const godot::Ref<EnemyTroopData> troop = get_troop_by_id(p_troop_id);
	if (troop.is_valid() && !troop->get_display_name().is_empty()) {
		return troop->get_display_name();
	}
	return p_troop_id;
}

} // namespace hrpg
