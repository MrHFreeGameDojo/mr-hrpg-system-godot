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
	BATTLE_STATE_ESCAPED = 10,
	BATTLE_STATE_DRAW = 11,
	BATTLE_STATE_ABORTED = 12
};

// システムDB：戦闘敗北条件
enum BattleDefeatCondition : int32_t {
	BATTLE_DEFEAT_ALL_KO = 0,     // 味方全滅
	BATTLE_DEFEAT_LEADER_KO = 1   // リーダー戦闘不能
};

// 敵グループDB：勝利条件
enum TroopVictoryCondition : int32_t {
	TROOP_VICTORY_ALL_ENEMIES = 0,     // 敵全体の全滅
	TROOP_VICTORY_SPECIFIC_ENEMIES = 1 // 指定敵の全滅
};

// 敵グループDB：ターン経過での勝利判定
enum TroopTurnLimitResult : int32_t {
	TROOP_TURN_RESULT_VICTORY = 0, // 勝利
	TROOP_TURN_RESULT_DEFEAT = 1,  // 敗北
	TROOP_TURN_RESULT_DRAW = 2,    // 引き分け
	TROOP_TURN_RESULT_ABORT = 3    // 中断
};

// 敵グループDB：連戦条件種別（全9種）
enum EnemyTroopChainConditionType : int32_t {
	CHAIN_COND_PROBABILITY = 0,     // A値の確率
	CHAIN_COND_CHAIN_COUNT_LE = 1,  // 連戦回数が B値 以下
	CHAIN_COND_CHAIN_COUNT_GE = 2,  // 連戦回数が C値 以上
	CHAIN_COND_CHAIN_COUNT_MOD = 3, // 連戦回数が (D値 + (E値 * n)) と同じ
	CHAIN_COND_FLAG_ON = 4,         // フラグが ON
	CHAIN_COND_FLAG_OFF = 5,        // フラグが OFF
	CHAIN_COND_TURN_LE = 6,         // 現在ターン数が F値 以下
	CHAIN_COND_TURN_GE = 7,         // 現在ターン数が G値 以上
	CHAIN_COND_TURN_MOD = 8         // 現在ターン数が (H値 + (I値 * n)) と同じ
};

// 敵バトラー：撃破エフェクト種別
enum EnemyDefeatEffect : int32_t {
	DEFEAT_EFFECT_NORMAL = 0,  // 通常（一瞬真っ赤→フェードアウト消滅）
	DEFEAT_EFFECT_BOSS = 1,    // ボス撃破（フラッシュ→下から徐々に消えながら崩落）
	DEFEAT_EFFECT_INSTANT = 2, // 瞬間消去
	DEFEAT_EFFECT_KEEP = 3     // 消えない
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

// 状態異常の持続ターン計算方式
enum StatusDurationCalcMode : int32_t {
	STATUS_DURATION_OVERWRITE = 0, // 上書き（既存仕様）
	STATUS_DURATION_ADD = 1        // 加算（上限でクランプ）
};

// 状態異常の終了タイミング
enum StatusEndTiming : int32_t {
	STATUS_END_TIMING_TURN_START = 0,    // ターン開始時
	STATUS_END_TIMING_BEFORE_ACTION = 1, // 自分の行動の直前（複数回行動は1回目のみ）
	STATUS_END_TIMING_AFTER_ACTION = 2,  // 自分の行動が終わった時（既存互換デフォルト）
	STATUS_END_TIMING_TURN_END = 3       // ターン終了時（生存・戦闘不能問わず全バトラー）
};

// アイテム・装備の使用後変化モード
enum ItemTransformMode : int32_t {
	ITEM_TRANSFORM_NONE = 0,      // なし（消費しない・繰り返し使用可能）
	ITEM_TRANSFORM_SKILL = 1,     // スキル（アイテムカテゴリ）へ変化
	ITEM_TRANSFORM_EQUIPMENT = 2, // 装備へ変化
	ITEM_TRANSFORM_DISAPPEAR = 3  // 消滅（1個消費・変化先なし）
};

// 能力値依存能力値変化・状態効果量代入で参照・代入可能な能力値種別
enum DependentStatType : int32_t {
	DEP_STAT_NONE = 0,
	DEP_STAT_MAX_HP = 1,
	DEP_STAT_MAX_MP = 2,
	DEP_STAT_ATTACK = 3,
	DEP_STAT_DEFENSE = 4,
	DEP_STAT_MAGIC_ATTACK = 5,
	DEP_STAT_MAGIC_DEFENSE = 6,
	DEP_STAT_AGILITY = 7,
	DEP_STAT_CUSTOM_1 = 8,
	DEP_STAT_CUSTOM_2 = 9,
	DEP_STAT_CUSTOM_3 = 10,
	DEP_STAT_CUSTOM_4 = 11,
	DEP_STAT_CUSTOM_5 = 12,
	DEP_STAT_HP_REGEN_FLAT = 13, // 代入先のみ（HP自動回復・固定値）
	DEP_STAT_MP_REGEN_FLAT = 14  // 代入先のみ（MP自動回復・固定値）
};

// 先制攻撃・不意打ちの判定モード
enum PreemptiveMode : int32_t {
	PREEMPTIVE_MODE_NONE = 0,             // なし（判定を行わない）
	PREEMPTIVE_MODE_RANDOM = 1,           // 確率判定
	PREEMPTIVE_MODE_FORCE_PREEMPTIVE = 2, // 先制攻撃確定
	PREEMPTIVE_MODE_FORCE_SURPRISE = 3    // 不意打ち確定
};

// 戦闘開始時の先制・不意打ち結果
enum BattleInitiativeResult : int32_t {
	INITIATIVE_NORMAL = 0,     // 通常開始
	INITIATIVE_PREEMPTIVE = 1, // 先制攻撃
	INITIATIVE_SURPRISE = 2    // 不意打ち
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

// オートバトル作戦タイプ（全5種）
enum AutoBattleTactic : int32_t {
	AUTO_TACTIC_BALANCED = 0, // バランス型（回復ライン50%）
	AUTO_TACTIC_ATTACK = 1,   // 攻撃型（回復ライン10%）
	AUTO_TACTIC_HEAL = 2,     // 回復型（回復ライン80%）
	AUTO_TACTIC_SUPPORT = 3,  // 補助型（回復ライン40%・攻撃技不使用）
	AUTO_TACTIC_SAVE = 4      // 節約型（回復ライン50%・コスト/CTありスキル不使用）
};

// ジャマーのトリガー種別（全18種・「味方」「敵」はジャマー保持者から見た相対陣営）
enum JammerTriggerType : int32_t {
	JAMMER_TRIGGER_ALLY_ATTACK = 0,         // 味方が敵を攻撃した時（対象：味方が攻撃した敵）
	JAMMER_TRIGGER_ENEMY_ATTACK = 1,        // 敵が自分を攻撃した時（対象：攻撃した敵・割り込み可）
	JAMMER_TRIGGER_ALLY_HEAL = 2,           // 味方が味方を回復した時（対象：回復された味方）
	JAMMER_TRIGGER_ENEMY_HEAL = 3,          // 敵が敵を回復した時（対象：回復された敵）
	JAMMER_TRIGGER_ENEMY_BUFF = 4,          // 敵が敵を強化した時（対象：強化された敵）
	JAMMER_TRIGGER_ENEMY_DEBUFF = 5,        // 敵が味方を弱体した時（対象：弱体された味方）
	JAMMER_TRIGGER_ENEMY_ITEM = 6,          // 敵がアイテムを使用した時（対象：使用した敵・割り込み可）
	JAMMER_TRIGGER_BATTLE_START = 7,        // 戦闘開始時（対象：パターンA DB設定準拠）
	JAMMER_TRIGGER_TURN_START = 8,          // ターン開始時（対象：パターンA DB設定準拠）
	JAMMER_TRIGGER_TURN_END = 9,            // ターン終了時（対象：パターンA DB設定準拠）
	JAMMER_TRIGGER_SELF_TAKE_DAMAGE = 10,   // 自分被ダメージ時（対象：パターンB 自分を攻撃した敵／対味方無効）
	JAMMER_TRIGGER_SELF_EVADE = 11,         // 自分回避時（対象：パターンB 自分を攻撃した敵／対味方無効）
	JAMMER_TRIGGER_SELF_GUARD = 12,         // 自分ガード時（対象：パターンB 自分を攻撃した敵／対味方無効）
	JAMMER_TRIGGER_SELF_DEAL_DAMAGE = 13,   // 自分与ダメージ時（対象：パターンB 自分が攻撃した敵／対味方無効）
	JAMMER_TRIGGER_SELF_DEAL_CRITICAL = 14, // 自分与クリティカル時（対象：パターンB 自分が攻撃した敵／対味方無効）
	JAMMER_TRIGGER_SELF_DEFEATED = 15,      // 自身戦闘不能時（対象：パターンB 自分にとどめをさした敵／対味方無効）
	JAMMER_TRIGGER_ALLY_DEFEATED = 16,      // 味方戦闘不能時（対象：パターンB 味方にとどめをさした敵／対味方無効）
	JAMMER_TRIGGER_ENEMY_DEFEATED = 17      // 敵戦闘不能時（自分または味方が敵を倒した時／対象：パターンA DB設定準拠）
};

// ジャマーの対象属性フィルタ種別
enum JammerElementFilterMode : int32_t {
	JAMMER_ELEMENT_ANY = 0,          // 条件なし
	JAMMER_ELEMENT_PHYSICAL_ALL = 1, // 物理攻撃すべて
	JAMMER_ELEMENT_MAGIC_ALL = 2,    // 魔法攻撃すべて
	JAMMER_ELEMENT_SPECIFIC = 3      // 属性DBの特定属性
};

// ジャマースキル計算時の参照能力ソース
enum JammerStatSource : int32_t {
	JAMMER_STAT_OWNER = 0,   // 発動者（ジャマー保持者）
	JAMMER_STAT_SUBJECT = 1  // 対象者（トリガーを引いた側／元の対象）
};

// ジャマーの発動スキルで「通常攻撃」を指定するための予約ID
static constexpr const char *JAMMER_NORMAL_ATTACK_SKILL_ID = "__normal_attack__";

// 弱点/耐性無視系8種の条件設定で「無条件ON」を指定するための予約ID
static constexpr const char *CONDITION_ID_ALWAYS_ON = "__always_on__";

// スキル・行動のターゲット範囲（全18種）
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
	TARGET_SCOPE_SELF_AND_ALL_ENEMIES = 13,   // 自分と敵全体
	TARGET_SCOPE_ENEMY_ROW = 14,              // 敵横一列
	TARGET_SCOPE_ENEMY_COL = 15,              // 敵縦一列
	TARGET_SCOPE_RANDOM_ENEMY_ROW = 16,       // 敵横ランダム一列
	TARGET_SCOPE_RANDOM_ENEMY_COL = 17        // 敵縦ランダム一列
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
	int32_t hp_delta = 0;       // 負ならダメージ、正なら回復（実HP変化量）
	int32_t raw_hp_delta = 0;   // HP上下限で丸める前の本来の算出HP変化量（ポップアップ・ログ表示用）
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
	bool is_original_heal = false;
	bool is_element_damage_evaluated = false;
	godot::String guard_se_override_id;
	bool revived = false;
	bool auto_revived = false;
	bool invincible_blocked = false;
	bool defeated = false;
	int32_t on_hit_hp_delta = 0;
	int32_t on_hit_mp_delta = 0;
	double on_hit_tp_delta = 0.0;
	bool modifier_applied = false;
	bool applied_buff_status = false;
	bool applied_debuff_status = false;
	godot::String applied_modifier_name;
	int32_t applied_modifier_turns = 0;
	std::vector<godot::String> applied_status_names;
	std::vector<int32_t> applied_status_turns;
	std::vector<godot::String> removed_status_names;
	std::vector<godot::String> status_messages;
	bool intimidated = false;
	bool captured = false;
	godot::String captured_skill_name;
	bool eaten = false;
	godot::String eaten_learned_skill_name;
	bool morphed_to_item = false;
	godot::String morphed_item_name;
	std::vector<godot::String> learned_skill_names;
	std::vector<godot::String> stat_growth_messages;
	std::vector<godot::String> stolen_item_names;
	int32_t stolen_gold = 0;
	int32_t shield_reduced = 0;
	int32_t shield_remaining = 0;
	bool shield_broken = false;
	godot::String shield_break_status_name;
	godot::String shield_break_animation_set_id;
	bool scanned = false;
	bool scan_failed = false;
	godot::Dictionary scan_data;
	bool atb_reset = false;

	godot::Dictionary to_dictionary() const {
		godot::Dictionary dict;
		dict["target_id"] = target_id;
		dict["hp_delta"] = hp_delta;
		dict["raw_hp_delta"] = raw_hp_delta;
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
		dict["is_original_heal"] = is_original_heal;
		dict["is_element_damage_evaluated"] = is_element_damage_evaluated;
		dict["guard_se_override_id"] = guard_se_override_id;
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
		dict["intimidated"] = intimidated;
		dict["captured"] = captured;
		dict["captured_skill_name"] = captured_skill_name;
		dict["eaten"] = eaten;
		dict["eaten_learned_skill_name"] = eaten_learned_skill_name;
		dict["morphed_to_item"] = morphed_to_item;
		dict["morphed_item_name"] = morphed_item_name;
		godot::Array learned_arr;
		for (const auto &sn : learned_skill_names) {
			learned_arr.push_back(sn);
		}
		dict["learned_skills"] = learned_arr;
		godot::Array growth_arr;
		for (const auto &gm : stat_growth_messages) {
			growth_arr.push_back(gm);
		}
		dict["stat_growth_messages"] = growth_arr;
		godot::Array stolen_arr;
		for (const auto &it : stolen_item_names) {
			stolen_arr.push_back(it);
		}
		dict["stolen_items"] = stolen_arr;
		dict["stolen_gold"] = stolen_gold;
		dict["shield_reduced"] = shield_reduced;
		dict["shield_remaining"] = shield_remaining;
		dict["shield_broken"] = shield_broken;
		dict["shield_break_status_name"] = shield_break_status_name;
		dict["shield_break_animation_set_id"] = shield_break_animation_set_id;
		dict["scanned"] = scanned;
		dict["scan_failed"] = scan_failed;
		dict["scan_data"] = scan_data;
		dict["atb_reset"] = atb_reset;
		return dict;
	}
};

// 1回の行動全体の実行結果
struct ActionExecutionResult {
	int32_t actor_id = -1;
	int32_t action_type = ACTION_TYPE_WAIT;
	int32_t damage_type = DAMAGE_TYPE_OTHER;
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
	godot::Dictionary consumed_equipments;
	godot::Dictionary gained_items;
	godot::Dictionary gained_equipments;
	godot::String used_equipment_id;
	godot::String transform_result_name;
	std::vector<godot::String> item_learned_skill_names;
	std::vector<godot::String> item_stat_growth_messages;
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
	bool is_jammer = false;
	bool jammer_interrupted = false;
	int32_t jammer_trigger_type = -1;
	godot::String jammer_message;
	bool chain_limit_exceeded = false;
	bool actor_escaped = false;
	int32_t chain_depth = 0;
	bool is_mimic = false;
	godot::String mimic_source_action_name;
	bool is_capture_release = false;
	int32_t total_stolen_gold = 0;
	bool enemy_full_heal_triggered = false;
	bool enemy_full_heal_blocked = false;
	int32_t enemy_full_heal_amount = 0;
	godot::String enemy_full_heal_animation_set_id;
	godot::String applied_battle_field_name;
	int32_t applied_battle_field_turns = 0;
	bool react_triggered = false;
	godot::String react_reason;
	bool use_cutin = false;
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
