#ifndef HRPG_BATTLE_TYPES_H
#define HRPG_BATTLE_TYPES_H

#include <cstdint>
#include <vector>

#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// 戦闘進行モード（ゲームシステムDBで設定）
enum BattleMode : int32_t {
	BATTLE_MODE_TURN_BASED = 0, // コマンド式ターン制
	BATTLE_MODE_ATB = 1         // ゲージ式アクティブタイムバトル (ATB)
};

// 戦闘ステートマシンの状態
enum BattleState : int32_t {
	BATTLE_STATE_IDLE = 0,
	BATTLE_STATE_INITIALIZING = 1,
	BATTLE_STATE_TURN_START = 2,
	BATTLE_STATE_TIMELINE_TICK = 3,
	BATTLE_STATE_WAIT_FOR_COMMAND = 4,
	BATTLE_STATE_EXECUTE_ACTION = 5,
	BATTLE_STATE_WAIT_FOR_PRESENTATION = 6,
	BATTLE_STATE_CHECK_BATTLE_END = 7,
	BATTLE_STATE_VICTORY = 8,
	BATTLE_STATE_DEFEAT = 9,
	BATTLE_STATE_ESCAPED = 10
};

// 所属陣営
enum BattleTeam : int32_t {
	BATTLE_TEAM_PLAYER = 0,
	BATTLE_TEAM_ENEMY = 1
};

// 行動種別
enum ActionType : int32_t {
	ACTION_TYPE_ATTACK = 0,         // 通常物理攻撃
	ACTION_TYPE_SKILL_PHYSICAL = 1, // 物理スキル
	ACTION_TYPE_SKILL_MAGIC = 2,    // 魔法スキル
	ACTION_TYPE_HEAL = 3,           // 回復スキル（対象蘇生オプション対応）
	ACTION_TYPE_GUARD = 4,          // 防御
	ACTION_TYPE_WAIT = 5,           // 待機
	ACTION_TYPE_BUFF_DEBUFF = 6,    // 状態異常・バフ/デバフ専用スキル
	ACTION_TYPE_ITEM = 7,           // アイテム使用
	ACTION_TYPE_PASSIVE = 8,        // パッシブスキル（使用不可・常時効果発動）
	ACTION_TYPE_ENEMY_ESCAPE = 9,   // 敵専用：逃げる
	ACTION_TYPE_ENEMY_SUMMON = 10,  // 敵専用：仲間を呼ぶ
	ACTION_TYPE_ENEMY_TRANSFORM = 11// 敵専用：変身
};

// ダメージタイプ（物理・魔法・その他）
// 物理: ガード率、与/被物理ダメージ、物理反射に影響
// 魔法: 与/被魔法ダメージ、魔法反射に影響
// その他: 物理・魔法系の増減・ガード率・反射に影響しない
enum DamageType : int32_t {
	DAMAGE_TYPE_OTHER = 0,
	DAMAGE_TYPE_PHYSICAL = 1,
	DAMAGE_TYPE_MAGIC = 2
};

// ダメージ/回復率上書きモード
enum DamageRateOverride : int32_t {
	DAMAGE_RATE_OVERRIDE_NONE = 0,     // 上書きなし（行動種別・ダメージタイプに従う）
	DAMAGE_RATE_OVERRIDE_PHYSICAL = 1, // 与える物理ダメージ率
	DAMAGE_RATE_OVERRIDE_MAGIC = 2,    // 与える魔法ダメージ率
	DAMAGE_RATE_OVERRIDE_HEAL = 3,     // 与える回復量
	DAMAGE_RATE_OVERRIDE_ITEM = 4      // 与えるアイテム効果量
};

// かばう種別
enum CoverType : int32_t {
	COVER_TYPE_NONE = 0,                             // なし
	COVER_TYPE_SELF_COVERS_SINGLE_ALLY = 1,          // 自分以外の味方単体を自分がかばう
	COVER_TYPE_SELF_COVERS_ALL_ALLIES = 2,           // 自分以外の味方全体を自分がかばう
	COVER_TYPE_SINGLE_ALLY_COVERS_SELF = 3,          // 自分以外の味方単体に自分を庇わせる
	COVER_TYPE_SINGLE_ALLY_COVERS_OTHER_ALLIES = 4,  // 自分以外の味方単体に対象以外の味方全体を庇わせる
	COVER_TYPE_SINGLE_ENEMY_COVERS_SELF = 5,         // 敵単体に自分を庇わせる
	COVER_TYPE_SINGLE_ENEMY_COVERS_ALL_ALLIES = 6    // 敵単体に味方全体を庇わせる
};

// 属性タイプ（最終属性倍率計算のグループ分類）
enum ElementType : int32_t {
	ELEMENT_TYPE_PHYSICAL_MAX = 0,   // 物理（最大値）
	ELEMENT_TYPE_MAGIC_MAX = 1,      // 魔法（最大値）
	ELEMENT_TYPE_OTHER_MAX = 2,      // その他（最大値）
	ELEMENT_TYPE_OTHER_MULTIPLY = 3  // その他（乗算）
};

// 属性耐性100%超（属性吸収）時の挙動モード（自動回復・被弾時回復用）
enum ElementAbsorbMode : int32_t {
	ELEMENT_ABSORB_CLAMP_ZERO = 0, // 0で止める
	ELEMENT_ABSORB_INVERT = 1      // ±を反転させる
};

// 汎用条件の比較モード
enum CompareMode : int32_t {
	COMPARE_MODE_NONE = 0,     // 指定なし
	COMPARE_MODE_GTE = 1,      // 指定値以上 (>=)
	COMPARE_MODE_LTE = 2,      // 指定値以下 (<=)
	COMPARE_MODE_EQ = 3,       // 指定値と同じ (==)
	COMPARE_MODE_MULTIPLE = 4  // 指定値の倍数 (% == 0)
};

// 状態異常の即死状態モード
enum InstantDeathMode : int32_t {
	INSTANT_DEATH_NONE = 0,       // 即死でない
	INSTANT_DEATH_WIPE_STATE = 1, // 全滅状態（全員が戦闘不能か全滅状態なら全滅）
	INSTANT_DEATH_KO = 2          // 付与されたらHPを0にして戦闘不能にする
};

// 状態異常の行動制限種別（数値が大きいほど優先度が高く上書きする）
// 行動不能 > 自分を攻撃 > 味方を攻撃 > 敵味方を攻撃 > 敵を攻撃 > 制限なし
enum ActionRestriction : int32_t {
	ACTION_RESTRICTION_NONE = 0,
	ACTION_RESTRICTION_ATTACK_ENEMY = 1,
	ACTION_RESTRICTION_ATTACK_ANY = 2,
	ACTION_RESTRICTION_ATTACK_ALLY = 3,
	ACTION_RESTRICTION_ATTACK_SELF = 4,
	ACTION_RESTRICTION_CANNOT_ACT = 5
};

// スキル・行動のターゲット範囲（全14種）
enum TargetScope : int32_t {
	TARGET_SCOPE_SINGLE_ENEMY = 0,            // 敵単体
	TARGET_SCOPE_ALL_ENEMIES = 1,             // 敵全体
	TARGET_SCOPE_SINGLE_ALLY = 2,             // 味方単体
	TARGET_SCOPE_ALL_ALLIES = 3,              // 味方全体
	TARGET_SCOPE_SELF = 4,                    // 自分自身
	TARGET_SCOPE_RANDOM_ALLY = 5,             // 味方一人ランダム
	TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF = 6, // 自分以外味方単体
	TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF = 7,  // 自分以外味方全体
	TARGET_SCOPE_RANDOM_ENEMY = 8,            // 敵1体ランダム
	TARGET_SCOPE_ALL_BOTH = 9,                // 敵味方全体
	TARGET_SCOPE_RANDOM_BOTH = 10,            // 敵味方ランダム
	TARGET_SCOPE_ALL_BOTH_EXCEPT_SELF = 11,   // 自分以外敵味方全体
	TARGET_SCOPE_SELF_AND_SINGLE_ENEMY = 12,  // 自分と敵単体
	TARGET_SCOPE_SELF_AND_ALL_ENEMIES = 13    // 自分と敵全体
};

// バフ・デバフの対象ステータス種別（単体モディファイア互換用）
enum StatType : int32_t {
	STAT_TYPE_NONE = 0,
	STAT_TYPE_ATTACK = 1,
	STAT_TYPE_DEFENSE = 2,
	STAT_TYPE_MAGIC_ATTACK = 3,
	STAT_TYPE_MAGIC_DEFENSE = 4,
	STAT_TYPE_AGILITY = 5,
	STAT_TYPE_CUSTOM_1 = 6,
	STAT_TYPE_CUSTOM_2 = 7,
	STAT_TYPE_CUSTOM_3 = 8,
	STAT_TYPE_CUSTOM_4 = 9,
	STAT_TYPE_CUSTOM_5 = 10,
	STAT_TYPE_HIT_RATE = 11,
	STAT_TYPE_EVASION_RATE = 12,
	STAT_TYPE_CRITICAL_RATE = 13,
	STAT_TYPE_GUARD_RATE = 14,
	STAT_TYPE_PHYSICAL_DAMAGE_BONUS_RATE = 15,
	STAT_TYPE_MAGIC_DAMAGE_BONUS_RATE = 16,
	STAT_TYPE_HEAL_BONUS_RATE = 17,
	STAT_TYPE_ITEM_EFFECT_RATE = 18,
	STAT_TYPE_MP_COST_REDUCTION_RATE = 19,
	STAT_TYPE_TP_CHARGE_RATE = 20
};

// バトラーへ付与される単体バフ・デバフ（後方互換用）
struct StatusModifier {
	godot::String modifier_id;
	godot::String display_name;
	int32_t stat_type = STAT_TYPE_NONE;
	double multiplier = 1.0;
	int32_t flat_bonus = 0;
	double flat_rate_bonus = 0.0;
	int32_t remaining_turns = 1;
	bool just_applied = false;

	bool is_buff() const {
		return multiplier > 1.0 || (multiplier == 1.0 && (flat_bonus > 0 || flat_rate_bonus > 0.0));
	}

	bool is_debuff() const {
		return multiplier < 1.0 || (multiplier == 1.0 && (flat_bonus < 0 || flat_rate_bonus < 0.0));
	}

	godot::Dictionary to_dictionary() const {
		godot::Dictionary dict;
		dict["modifier_id"] = modifier_id;
		dict["display_name"] = display_name;
		dict["stat_type"] = stat_type;
		dict["multiplier"] = multiplier;
		dict["flat_bonus"] = flat_bonus;
		dict["flat_rate_bonus"] = flat_rate_bonus;
		dict["remaining_turns"] = remaining_turns;
		dict["is_buff"] = is_buff();
		dict["is_debuff"] = is_debuff();
		return dict;
	}
};

// 単一対象に対する1ヒット分の行動結果（C++内部計算用）
struct TargetEffectResult {
	int32_t target_id = -1;
	int32_t hp_delta = 0;
	int32_t mp_delta = 0;
	double tp_delta = 0.0;
	double tp_damage_delta = 0.0;
	int32_t drained_hp = 0;
	int32_t drained_mp = 0;
	double drained_tp = 0.0;
	bool is_missed = false;
	bool is_evaded = false;
	bool is_critical = false;
	bool is_critical_nullified = false;
	bool is_guarded = false;
	bool is_passive_guard = false;
	bool is_skill_reflected = false;
	int32_t reflected_by_id = -1;
	int32_t reflected_damage = 0;
	bool is_covered = false;
	int32_t covered_by_id = -1;
	int32_t original_target_id = -1;
	bool is_metal_body_reduced = false;
	double element_multiplier = 1.0;
	bool revived = false;
	bool auto_revived = false;
	bool invincible_blocked = false;
	bool defeated = false;
	int32_t on_hit_hp_delta = 0;
	int32_t on_hit_mp_delta = 0;
	double on_hit_tp_delta = 0.0;
	bool modifier_applied = false;
	godot::String applied_modifier_name;
	int32_t applied_modifier_turns = 0;
	std::vector<godot::String> applied_status_names;
	std::vector<int32_t> applied_status_turns;
	std::vector<godot::String> removed_status_names;
	std::vector<godot::String> status_messages;

	godot::Dictionary to_dictionary() const {
		godot::Dictionary dict;
		dict["target_id"] = target_id;
		dict["hp_delta"] = hp_delta;
		dict["mp_delta"] = mp_delta;
		dict["tp_delta"] = tp_delta;
		dict["tp_damage_delta"] = tp_damage_delta;
		dict["drained_hp"] = drained_hp;
		dict["drained_mp"] = drained_mp;
		dict["drained_tp"] = drained_tp;
		dict["is_missed"] = is_missed;
		dict["is_evaded"] = is_evaded;
		dict["is_critical"] = is_critical;
		dict["is_critical_nullified"] = is_critical_nullified;
		dict["is_guarded"] = is_guarded;
		dict["is_passive_guard"] = is_passive_guard;
		dict["is_skill_reflected"] = is_skill_reflected;
		dict["reflected_by_id"] = reflected_by_id;
		dict["reflected_damage"] = reflected_damage;
		dict["is_covered"] = is_covered;
		dict["covered_by_id"] = covered_by_id;
		dict["original_target_id"] = original_target_id;
		dict["is_metal_body_reduced"] = is_metal_body_reduced;
		dict["element_multiplier"] = element_multiplier;
		dict["revived"] = revived;
		dict["auto_revived"] = auto_revived;
		dict["invincible_blocked"] = invincible_blocked;
		dict["defeated"] = defeated;
		dict["on_hit_hp_delta"] = on_hit_hp_delta;
		dict["on_hit_mp_delta"] = on_hit_mp_delta;
		dict["on_hit_tp_delta"] = on_hit_tp_delta;
		dict["modifier_applied"] = modifier_applied;
		dict["applied_modifier_name"] = applied_modifier_name;
		dict["applied_modifier_turns"] = applied_modifier_turns;

		godot::Array status_arr;
		for (size_t i = 0; i < applied_status_names.size(); ++i) {
			godot::Dictionary s;
			s["name"] = applied_status_names[i];
			s["turns"] = (i < applied_status_turns.size()) ? applied_status_turns[i] : 0;
			status_arr.push_back(s);
		}
		dict["applied_statuses"] = status_arr;

		godot::Array removed_arr;
		for (const auto &name : removed_status_names) {
			removed_arr.push_back(name);
		}
		dict["removed_statuses"] = removed_arr;

		godot::Array msg_arr;
		for (const auto &m : status_messages) {
			msg_arr.push_back(m);
		}
		dict["status_messages"] = msg_arr;
		return dict;
	}
};

// 1回の行動全体の実行結果
struct ActionExecutionResult {
	int32_t actor_id = -1;
	int32_t action_type = ACTION_TYPE_WAIT;
	godot::String skill_id;
	godot::String action_name;
	godot::String use_message;
	int32_t activation_count = 1;
	int32_t actor_hp_delta = 0;
	int32_t actor_mp_delta = 0;
	double actor_tp_delta = 0.0;
	int32_t actor_gold_delta = 0;
	godot::String actor_var_cost_key;
	int64_t actor_var_cost_delta = 0;
	godot::Dictionary consumed_items;
	int32_t actor_regen_hp_delta = 0;
	int32_t actor_regen_mp_delta = 0;
	double actor_regen_tp_delta = 0.0;
	int32_t remaining_actions = 0;
	bool succeeded = false;
	godot::String failure_reason;
	std::vector<TargetEffectResult> target_results;
	std::vector<godot::String> self_applied_status_names;
	std::vector<int32_t> self_applied_status_turns;
	std::vector<godot::String> self_removed_status_names;
	std::vector<godot::String> expired_modifiers;
	std::vector<godot::String> status_messages;
	bool aoe_expanded = false;
	int32_t restricted_action_mode = ACTION_RESTRICTION_NONE;
	godot::String applied_cover_summary;
	bool escape_failed = false;
	bool is_followup = false;
	bool is_reserved_trigger = false;
	bool chain_limit_exceeded = false;
	bool actor_escaped = false;
	int32_t chain_depth = 0;
};

// 追撃・武器依存追撃・将来のカウンター／ジャマー等で共通利用する連鎖ネスト上限ガード。
static constexpr int32_t MAX_ACTION_CHAIN_DEPTH = 100;

struct ActionChainGuard {
	int32_t current_depth = 0;
	int32_t max_depth = MAX_ACTION_CHAIN_DEPTH;
	bool limit_exceeded = false;
	godot::String last_error_message;

	void reset(int32_t p_max_depth = MAX_ACTION_CHAIN_DEPTH) {
		current_depth = 0;
		max_depth = (p_max_depth > 0) ? p_max_depth : MAX_ACTION_CHAIN_DEPTH;
		limit_exceeded = false;
		last_error_message = godot::String();
	}

	bool try_enter(const godot::String &p_context_label = godot::String::utf8("追撃")) {
		if (current_depth >= max_depth) {
			limit_exceeded = true;
			last_error_message = p_context_label
					+ godot::String::utf8("の連鎖ネスト回数が上限（")
					+ godot::String::num_int64(max_depth)
					+ godot::String::utf8("回）に達したため、処理を中断しました。");
			return false;
		}
		++current_depth;
		return true;
	}

	void leave() {
		if (current_depth > 0) {
			--current_depth;
		}
	}

	int32_t get_depth() const {
		return current_depth;
	}

	bool is_limit_exceeded() const {
		return limit_exceeded;
	}
};

class ScopedActionChainStep {
private:
	ActionChainGuard *guard = nullptr;
	bool entered = false;

public:
	ScopedActionChainStep(ActionChainGuard *p_guard, const godot::String &p_context_label = godot::String::utf8("追撃"))
			: guard(p_guard) {
		if (guard != nullptr) {
			entered = guard->try_enter(p_context_label);
		}
	}
	~ScopedActionChainStep() {
		if (guard != nullptr && entered) {
			guard->leave();
		}
	}
	bool is_entered() const { return entered; }
	ScopedActionChainStep(const ScopedActionChainStep &) = delete;
	ScopedActionChainStep &operator=(const ScopedActionChainStep &) = delete;
};

} // namespace hrpg

#endif // HRPG_BATTLE_TYPES_H
