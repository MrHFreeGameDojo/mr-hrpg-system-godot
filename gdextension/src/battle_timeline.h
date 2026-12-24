#ifndef HRPG_BATTLE_TIMELINE_H
#define HRPG_BATTLE_TIMELINE_H

#include <cstdint>
#include <deque>
#include <unordered_set>
#include <vector>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

#include "battler_state.h"

namespace hrpg {

// 戦闘進行（タイムライン / ターンキュー）の抽象基底インターフェース。
// Strategy パターンにより、同じ BattleManager・BattlerState のまま
// 「コマンド式ターン制」と「ゲージ式 ATB」を切り替え可能にする。
class IBattleTimeline {
public:
	virtual ~IBattleTimeline() = default;

	// 戦闘開始時またはモード切替時の初期化
	virtual void initialize(const std::vector<godot::Ref<BattlerState>> &p_battlers) = 0;

	// ラウンド開始処理（ターン制では行動順キューを構築、ATBでは必要に応じて継続）
	virtual void start_round(const std::vector<godot::Ref<BattlerState>> &p_battlers) = 0;

	// フレーム更新（ATBではゲージ加算、ターン制では処理なし）
	virtual void tick(double p_delta, double p_speed_scale, const std::vector<godot::Ref<BattlerState>> &p_battlers) = 0;

	// 行動可能なバトラーが待機しているか（戦闘不能バトラーは除外）
	virtual bool has_ready_battler(const std::vector<godot::Ref<BattlerState>> &p_battlers) = 0;

	// 次に行動すべきバトラーの instance_id を取り出す（該当なしの場合は -1）
	virtual int32_t pop_next_ready_battler_id(const std::vector<godot::Ref<BattlerState>> &p_battlers) = 0;

	// 行動完了時の後処理（ATBゲージリセット、行動済みフラグ更新など）
	virtual void on_action_completed(const godot::Ref<BattlerState> &p_actor) = 0;

	// ATBゲージが強制リセットされたバトラーを待機キューから除外する
	virtual void on_battler_atb_reset(int32_t /*p_battler_id*/) {}

	// 先制攻撃・不意打ち用：次ラウンドで行動許可する陣営を指定 (-1=全陣営許可)
	virtual void set_first_round_allowed_team(int32_t /*p_team*/) {}

	// 現在のラウンドが完了したか（ターン制では全生存者が行動済み、ATBは連続進行のため false）
	virtual bool is_round_finished(const std::vector<godot::Ref<BattlerState>> &p_battlers) const = 0;

	// UI の行動順プレビュー表示用にバトラーID一覧を返す
	virtual godot::PackedInt32Array get_preview_order(const std::vector<godot::Ref<BattlerState>> &p_battlers) const = 0;

	// モード識別
	virtual int32_t get_mode() const = 0;
};

// コマンド式ターン制タイムライン。
// ラウンド開始時に生存バトラーを素早さ降順でソートし、順番に行動させる。
class TurnBasedTimeline : public IBattleTimeline {
private:
	std::deque<int32_t> turn_queue;
	int32_t first_round_allowed_team = -1;

	static godot::Ref<BattlerState> find_battler(const std::vector<godot::Ref<BattlerState>> &p_battlers, int32_t p_id);
	void prune_invalid_entries(const std::vector<godot::Ref<BattlerState>> &p_battlers);

public:
	void initialize(const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	void start_round(const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	void tick(double p_delta, double p_speed_scale, const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	bool has_ready_battler(const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	int32_t pop_next_ready_battler_id(const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	void on_action_completed(const godot::Ref<BattlerState> &p_actor) override;
	void set_first_round_allowed_team(int32_t p_team) override;
	bool is_round_finished(const std::vector<godot::Ref<BattlerState>> &p_battlers) const override;
	godot::PackedInt32Array get_preview_order(const std::vector<godot::Ref<BattlerState>> &p_battlers) const override;
	int32_t get_mode() const override;
};

// ゲージ式アクティブタイムバトル (ATB) タイムライン。
// 毎フレーム素早さに応じて ATB ゲージを蓄積し、満タンになったバトラーから行動キューへ追加する。
class AtbTimeline : public IBattleTimeline {
private:
	std::deque<int32_t> ready_queue;
	std::unordered_set<int32_t> queued_ids;

	static godot::Ref<BattlerState> find_battler(const std::vector<godot::Ref<BattlerState>> &p_battlers, int32_t p_id);
	void prune_invalid_entries(const std::vector<godot::Ref<BattlerState>> &p_battlers);

public:
	void initialize(const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	void start_round(const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	void tick(double p_delta, double p_speed_scale, const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	bool has_ready_battler(const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	int32_t pop_next_ready_battler_id(const std::vector<godot::Ref<BattlerState>> &p_battlers) override;
	void on_action_completed(const godot::Ref<BattlerState> &p_actor) override;
	void on_battler_atb_reset(int32_t p_battler_id) override;
	bool is_round_finished(const std::vector<godot::Ref<BattlerState>> &p_battlers) const override;
	godot::PackedInt32Array get_preview_order(const std::vector<godot::Ref<BattlerState>> &p_battlers) const override;
	int32_t get_mode() const override;
};

} // namespace hrpg

#endif // HRPG_BATTLE_TIMELINE_H
