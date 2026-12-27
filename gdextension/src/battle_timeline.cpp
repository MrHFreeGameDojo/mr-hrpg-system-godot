#include "battle_timeline.h"

#include <algorithm>
#include <utility>

#include "battle_types.h"

namespace hrpg {

// ============================================================================
// TurnBasedTimeline
// ============================================================================

godot::Ref<BattlerState> TurnBasedTimeline::find_battler(
		const std::vector<godot::Ref<BattlerState>> &p_battlers,
		int32_t p_id) {
	for (const auto &battler : p_battlers) {
		if (battler.is_valid() && battler->get_instance_id() == p_id) {
			return battler;
		}
	}
	return godot::Ref<BattlerState>();
}

void TurnBasedTimeline::prune_invalid_entries(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	while (!turn_queue.empty()) {
		const godot::Ref<BattlerState> front_battler = find_battler(p_battlers, turn_queue.front());
		if (front_battler.is_valid() && front_battler->is_alive()) {
			break;
		}
		turn_queue.pop_front();
	}
}

void TurnBasedTimeline::initialize(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	turn_queue.clear();
	first_round_allowed_team = -1;
	for (const auto &battler : p_battlers) {
		if (battler.is_valid()) {
			battler->set_has_acted_this_turn(false);
		}
	}
}

void TurnBasedTimeline::set_first_round_allowed_team(int32_t p_team) {
	first_round_allowed_team = p_team;
}

void TurnBasedTimeline::set_agility_atb_variance(double p_variance) {
	agility_variance = std::clamp(p_variance, 0.0, 1.0);
}

void TurnBasedTimeline::set_random_seed(uint32_t p_seed) {
	if (p_seed == 0) {
		std::random_device rd;
		rng.seed(rd());
	} else {
		rng.seed(p_seed);
	}
}

void TurnBasedTimeline::start_round(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	turn_queue.clear();

	const int32_t allowed_team = first_round_allowed_team;
	first_round_allowed_team = -1;

	// 生存バトラーを抽出し、行動優先度・揺らぎ込み敏捷性降順（同値は instance_id 昇順）でソート
	struct SortEntry {
		godot::Ref<BattlerState> battler;
		int32_t priority = 0;
		double rolled_agility = 0.0;
	};
	std::vector<SortEntry> alive_entries;
	alive_entries.reserve(p_battlers.size());

	std::uniform_real_distribution<double> var_dist(-agility_variance, agility_variance);

	for (const auto &battler : p_battlers) {
		if (battler.is_valid() && battler->is_alive()) {
			battler->set_has_acted_this_turn(false);
			if (allowed_team >= 0 && battler->get_team() != allowed_team) {
				battler->set_has_acted_this_turn(true);
				continue;
			}
			double eff_agi = static_cast<double>(battler->get_effective_agility());
			if (agility_variance > 0.0) {
				const double mult = std::max(0.01, 1.0 + var_dist(rng));
				eff_agi *= mult;
			}
			alive_entries.push_back({ battler, battler->get_effective_action_priority(), eff_agi });
		}
	}

	std::sort(alive_entries.begin(), alive_entries.end(),
			[](const SortEntry &a, const SortEntry &b) {
				// 行動優先度が高いほど先に動く（素早さより優先）
				if (a.priority != b.priority) {
					return a.priority > b.priority;
				}
				if (std::abs(a.rolled_agility - b.rolled_agility) > 1e-6) {
					return a.rolled_agility > b.rolled_agility;
				}
				return a.battler->get_instance_id() < b.battler->get_instance_id();
			});

	for (const auto &entry : alive_entries) {
		turn_queue.push_back(entry.battler->get_instance_id());
	}
}

void TurnBasedTimeline::tick(
		double /*p_delta*/,
		double /*p_speed_scale*/,
		const std::vector<godot::Ref<BattlerState>> & /*p_battlers*/) {
	// コマンド式ターン制では時間経過による進行を行わない
}

bool TurnBasedTimeline::has_ready_battler(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	prune_invalid_entries(p_battlers);
	return !turn_queue.empty();
}

int32_t TurnBasedTimeline::pop_next_ready_battler_id(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	prune_invalid_entries(p_battlers);
	if (turn_queue.empty()) {
		return -1;
	}
	const int32_t next_id = turn_queue.front();
	turn_queue.pop_front();
	return next_id;
}

void TurnBasedTimeline::on_action_completed(const godot::Ref<BattlerState> &p_actor) {
	if (p_actor.is_valid()) {
		p_actor->set_has_acted_this_turn(true);
	}
}

bool TurnBasedTimeline::is_round_finished(const std::vector<godot::Ref<BattlerState>> &p_battlers) const {
	for (const int32_t id : turn_queue) {
		const godot::Ref<BattlerState> battler = find_battler(p_battlers, id);
		if (battler.is_valid() && battler->is_alive()) {
			return false;
		}
	}
	return true;
}

godot::PackedInt32Array TurnBasedTimeline::get_preview_order(
		const std::vector<godot::Ref<BattlerState>> &p_battlers) const {
	godot::PackedInt32Array preview;
	for (const int32_t id : turn_queue) {
		const godot::Ref<BattlerState> battler = find_battler(p_battlers, id);
		if (battler.is_valid() && battler->is_alive()) {
			preview.push_back(id);
		}
	}
	return preview;
}

int32_t TurnBasedTimeline::get_mode() const {
	return BATTLE_MODE_TURN_BASED;
}

// ============================================================================
// AtbTimeline
// ============================================================================

godot::Ref<BattlerState> AtbTimeline::find_battler(
		const std::vector<godot::Ref<BattlerState>> &p_battlers,
		int32_t p_id) {
	for (const auto &battler : p_battlers) {
		if (battler.is_valid() && battler->get_instance_id() == p_id) {
			return battler;
		}
	}
	return godot::Ref<BattlerState>();
}

void AtbTimeline::prune_invalid_entries(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	while (!ready_queue.empty()) {
		const int32_t front_id = ready_queue.front();
		const godot::Ref<BattlerState> front_battler = find_battler(p_battlers, front_id);
		if (front_battler.is_valid() && front_battler->is_alive() && front_battler->is_atb_ready()) {
			break;
		}
		ready_queue.pop_front();
		queued_ids.erase(front_id);
	}
}

void AtbTimeline::on_battler_atb_reset(int32_t p_battler_id) {
	if (p_battler_id < 0) {
		return;
	}
	ready_queue.erase(
			std::remove(ready_queue.begin(), ready_queue.end(), p_battler_id),
			ready_queue.end());
	queued_ids.erase(p_battler_id);
}

void AtbTimeline::initialize(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	ready_queue.clear();
	queued_ids.clear();

	// 戦闘開始時（またはモード切替時）に既に満タンのバトラーがいればキューへ登録
	for (const auto &battler : p_battlers) {
		if (battler.is_valid() && battler->is_alive() && battler->is_atb_ready()) {
			const int32_t id = battler->get_instance_id();
			ready_queue.push_back(id);
			queued_ids.insert(id);
		}
	}
}

void AtbTimeline::start_round(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	// ATB は連続進行のため、無効エントリの掃除のみ行う
	prune_invalid_entries(p_battlers);
}

void AtbTimeline::tick(
		double p_delta,
		double p_speed_scale,
		const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	if (p_delta <= 0.0) {
		return;
	}

	// 同フレームで複数人が満タンに達した場合は素早さ降順で登録する
	std::vector<godot::Ref<BattlerState>> newly_ready;

	for (const auto &battler : p_battlers) {
		if (!battler.is_valid() || !battler->is_alive()) {
			continue;
		}
		const int32_t id = battler->get_instance_id();
		if (queued_ids.find(id) != queued_ids.end()) {
			continue;
		}

		battler->advance_atb(p_delta, p_speed_scale);
		if (battler->is_atb_ready()) {
			newly_ready.push_back(battler);
		}
	}

	if (!newly_ready.empty()) {
		std::sort(newly_ready.begin(), newly_ready.end(),
				[](const godot::Ref<BattlerState> &a, const godot::Ref<BattlerState> &b) {
					const int32_t agi_a = a->get_effective_agility();
					const int32_t agi_b = b->get_effective_agility();
					if (agi_a != agi_b) {
						return agi_a > agi_b;
					}
					return a->get_instance_id() < b->get_instance_id();
				});

		for (const auto &battler : newly_ready) {
			const int32_t id = battler->get_instance_id();
			ready_queue.push_back(id);
			queued_ids.insert(id);
		}
	}
}

bool AtbTimeline::has_ready_battler(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	prune_invalid_entries(p_battlers);
	return !ready_queue.empty();
}

int32_t AtbTimeline::pop_next_ready_battler_id(const std::vector<godot::Ref<BattlerState>> &p_battlers) {
	prune_invalid_entries(p_battlers);
	if (ready_queue.empty()) {
		return -1;
	}
	const int32_t next_id = ready_queue.front();
	ready_queue.pop_front();
	// アクティブATBでコマンド入力中に tick() が呼ばれても重複登録されないよう、
	// queued_ids からの解除は on_action_completed() 時に行う。
	return next_id;
}

void AtbTimeline::set_agility_atb_variance(double p_variance) {
	atb_variance = std::clamp(p_variance, 0.0, 1.0);
}

void AtbTimeline::set_random_seed(uint32_t p_seed) {
	if (p_seed == 0) {
		std::random_device rd;
		rng.seed(rd());
	} else {
		rng.seed(p_seed);
	}
}

void AtbTimeline::on_action_completed(const godot::Ref<BattlerState> &p_actor) {
	on_action_completed_with_cost(p_actor, 1.0);
}

void AtbTimeline::on_action_completed_with_cost(const godot::Ref<BattlerState> &p_actor, double p_cost_multiplier) {
	if (p_actor.is_valid()) {
		double var_mult = 1.0;
		if (atb_variance > 0.0) {
			std::uniform_real_distribution<double> var_dist(-atb_variance, atb_variance);
			var_mult = std::max(0.0, 1.0 + var_dist(rng));
		}
		const double total_cost_mult = std::max(0.0, p_cost_multiplier * var_mult);
		p_actor->consume_atb_with_multiplier(total_cost_mult);
		queued_ids.erase(p_actor->get_instance_id());
	}
}

bool AtbTimeline::is_round_finished(const std::vector<godot::Ref<BattlerState>> & /*p_battlers*/) const {
	// ATB では固定ラウンド終了という概念を持たず、常に TIMELINE_TICK へ戻す
	return false;
}

godot::PackedInt32Array AtbTimeline::get_preview_order(
		const std::vector<godot::Ref<BattlerState>> &p_battlers) const {
	// まず既に行動待機キューに入っているバトラーを並べる
	godot::PackedInt32Array preview;
	std::unordered_set<int32_t> added_ids;

	for (const int32_t id : ready_queue) {
		const godot::Ref<BattlerState> battler = find_battler(p_battlers, id);
		if (battler.is_valid() && battler->is_alive()) {
			preview.push_back(id);
			added_ids.insert(id);
		}
	}

	// 残りの生存バトラーを「ゲージ満タンまでの推定残り時間」の昇順で追加
	struct Estimate {
		int32_t id;
		double remaining_time;
	};
	std::vector<Estimate> estimates;
	estimates.reserve(p_battlers.size());

	for (const auto &battler : p_battlers) {
		if (!battler.is_valid() || !battler->is_alive()) {
			continue;
		}
		const int32_t id = battler->get_instance_id();
		if (added_ids.find(id) != added_ids.end()) {
			continue;
		}
		const double remaining_gauge = std::max(0.0, BattlerState::ATB_MAX_GAUGE - battler->get_atb_gauge());
		const double speed = static_cast<double>(std::max(1, battler->get_effective_agility()));
		estimates.push_back({ id, remaining_gauge / speed });
	}

	std::sort(estimates.begin(), estimates.end(), [](const Estimate &a, const Estimate &b) {
		if (a.remaining_time != b.remaining_time) {
			return a.remaining_time < b.remaining_time;
		}
		return a.id < b.id;
	});

	for (const auto &entry : estimates) {
		preview.push_back(entry.id);
	}
	return preview;
}

int32_t AtbTimeline::get_mode() const {
	return BATTLE_MODE_ATB;
}

} // namespace hrpg
