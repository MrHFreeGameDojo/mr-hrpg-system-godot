#ifndef HRPG_ANIMATION_DATABASE_H
#define HRPG_ANIMATION_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// 始点／終点の基準対象
enum AnimationTargetRef : int32_t {
	ANIM_TARGET_ACTOR = 0,         // 発動者
	ANIM_TARGET_TARGET = 1,        // 対象者
	ANIM_TARGET_SCREEN_CENTER = 2, // 画面中央
	ANIM_TARGET_ALL_TARGETS = 3,   // 始点用：全体対象用
	ANIM_TARGET_SAME_AS_START = 3, // 終点／中間点用：始点と同じ
	ANIM_TARGET_SAME_AS_MID = 4    // 終点用：中間点と同じ
};

// 始点／終点の基準位置（基準対象が発動者または対象者の場合のみ有効）
enum AnimationAnchorPos : int32_t {
	ANIM_ANCHOR_CENTER = 0, // 中央
	ANIM_ANCHOR_HEAD = 1,   // 対象の頭上
	ANIM_ANCHOR_FEET = 2    // 対象の足元
};

// スキル用アニメーション参照エントリのモード
enum SkillAnimationMode : int32_t {
	SKILL_ANIM_MODE_NONE = 0,          // なし
	SKILL_ANIM_MODE_NORMAL_ATTACK = 1, // 通常攻撃のアニメを使用
	SKILL_ANIM_MODE_SET = 2            // アニメーションセットDBから参照
};

// アニメーションパーツ内の再生効果音エントリ
class AnimationSeEntry : public godot::Resource {
	GDCLASS(AnimationSeEntry, godot::Resource)

private:
	godot::String se_id;
	int32_t frame = 0;

protected:
	static void _bind_methods();

public:
	AnimationSeEntry() = default;
	~AnimationSeEntry() override = default;

	void set_se_id(const godot::String &p_id);
	godot::String get_se_id() const;

	void set_frame(int32_t p_frame);
	int32_t get_frame() const;
};

// スキルで使用するアニメーション参照エントリ（複数設定可）
class SkillAnimationEntry : public godot::Resource {
	GDCLASS(SkillAnimationEntry, godot::Resource)

private:
	int32_t mode = SKILL_ANIM_MODE_NONE;
	godot::String animation_set_id;

protected:
	static void _bind_methods();

public:
	SkillAnimationEntry() = default;
	~SkillAnimationEntry() override = default;

	void set_mode(int32_t p_mode);
	int32_t get_mode() const;

	void set_animation_set_id(const godot::String &p_id);
	godot::String get_animation_set_id() const;
};

// アニメーションパーツ1件の定義（Effekseerエフェクト再生パラメータ）
class AnimationPartData : public godot::Resource {
	GDCLASS(AnimationPartData, godot::Resource)

private:
	godot::String part_id = "anim_part_1";
	godot::String display_name = godot::String::utf8("新規アニメパーツ");
	godot::String effect_file; // effects フォルダ内の .efkefc / .efk ファイル名または相対パス

	// 次アニメパーツ表示ウェイトフレーム数（60fps基準・0以上）
	int32_t next_part_wait_frames = 0;

	// 始点設定
	int32_t start_target_type = ANIM_TARGET_TARGET;
	int32_t start_anchor_pos = ANIM_ANCHOR_CENTER;
	double start_offset_x_min = 0.0;
	double start_offset_x_max = 0.0;
	double start_offset_y_min = 0.0;
	double start_offset_y_max = 0.0;
	double start_scale_x_min = 1.0;
	double start_scale_x_max = 1.0;
	double start_scale_y_min = 1.0;
	double start_scale_y_max = 1.0;
	double start_rot_x = 0.0;
	double start_rot_y = 0.0;
	double start_rot_z = 0.0;
	bool start_orient_to_move = false;

	// 中間点設定（OFF時は始点→終点の従来補間、ON時は始点→中間点→終点の2区間補間）
	bool mid_enabled = false;
	double mid_ratio = 0.5;
	int32_t mid_target_type = ANIM_TARGET_SAME_AS_START;
	int32_t mid_anchor_pos = ANIM_ANCHOR_CENTER;
	double mid_offset_x_min = 0.0;
	double mid_offset_x_max = 0.0;
	double mid_offset_y_min = 0.0;
	double mid_offset_y_max = 0.0;
	double mid_scale_x_min = 1.0;
	double mid_scale_x_max = 1.0;
	double mid_scale_y_min = 1.0;
	double mid_scale_y_max = 1.0;
	double mid_rot_x = 0.0;
	double mid_rot_y = 0.0;
	double mid_rot_z = 0.0;
	bool mid_orient_to_move = false;

	// 終点設定
	int32_t end_target_type = ANIM_TARGET_SAME_AS_START;
	int32_t end_anchor_pos = ANIM_ANCHOR_CENTER;
	double end_offset_x_min = 0.0;
	double end_offset_x_max = 0.0;
	double end_offset_y_min = 0.0;
	double end_offset_y_max = 0.0;
	double end_scale_x_min = 1.0;
	double end_scale_x_max = 1.0;
	double end_scale_y_min = 1.0;
	double end_scale_y_max = 1.0;
	double end_rot_x = 0.0;
	double end_rot_y = 0.0;
	double end_rot_z = 0.0;
	bool end_orient_to_move = false;

	// 曲線移動誤差（中間点OFF時は全体、ON時は前半: 始点→中間点）
	double curve_offset_x_min = 0.0;
	double curve_offset_x_max = 0.0;
	double curve_offset_y_min = 0.0;
	double curve_offset_y_max = 0.0;
	// 曲線移動誤差（後半: 中間点→終点、中間点ON時のみ有効）
	double curve_offset_2_x_min = 0.0;
	double curve_offset_2_x_max = 0.0;
	double curve_offset_2_y_min = 0.0;
	double curve_offset_2_y_max = 0.0;

	// 再生効果音リスト
	godot::TypedArray<AnimationSeEntry> se_entries;

	// 再生終了後再生アニメ・前倒しフレーム（60fps基準）
	godot::String on_end_part_id;
	int32_t end_lead_frames = 0;

protected:
	static void _bind_methods();

public:
	AnimationPartData() = default;
	~AnimationPartData() override = default;

	static double roll_range_safe(double p_min, double p_max);

	void set_part_id(const godot::String &p_id);
	godot::String get_part_id() const;
	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;
	void set_effect_file(const godot::String &p_file);
	godot::String get_effect_file() const;

	void set_next_part_wait_frames(int32_t p_frames);
	int32_t get_next_part_wait_frames() const;

	void set_start_target_type(int32_t p_v);
	int32_t get_start_target_type() const;
	void set_start_anchor_pos(int32_t p_v);
	int32_t get_start_anchor_pos() const;
	void set_start_offset_x_min(double p_v);
	double get_start_offset_x_min() const;
	void set_start_offset_x_max(double p_v);
	double get_start_offset_x_max() const;
	void set_start_offset_y_min(double p_v);
	double get_start_offset_y_min() const;
	void set_start_offset_y_max(double p_v);
	double get_start_offset_y_max() const;
	void set_start_scale_x_min(double p_v);
	double get_start_scale_x_min() const;
	void set_start_scale_x_max(double p_v);
	double get_start_scale_x_max() const;
	void set_start_scale_y_min(double p_v);
	double get_start_scale_y_min() const;
	void set_start_scale_y_max(double p_v);
	double get_start_scale_y_max() const;
	void set_start_rot_x(double p_v);
	double get_start_rot_x() const;
	void set_start_rot_y(double p_v);
	double get_start_rot_y() const;
	void set_start_rot_z(double p_v);
	double get_start_rot_z() const;
	void set_start_orient_to_move(bool p_v);
	bool get_start_orient_to_move() const;

	void set_mid_enabled(bool p_v);
	bool get_mid_enabled() const;
	void set_mid_ratio(double p_v);
	double get_mid_ratio() const;
	void set_mid_target_type(int32_t p_v);
	int32_t get_mid_target_type() const;
	void set_mid_anchor_pos(int32_t p_v);
	int32_t get_mid_anchor_pos() const;
	void set_mid_offset_x_min(double p_v);
	double get_mid_offset_x_min() const;
	void set_mid_offset_x_max(double p_v);
	double get_mid_offset_x_max() const;
	void set_mid_offset_y_min(double p_v);
	double get_mid_offset_y_min() const;
	void set_mid_offset_y_max(double p_v);
	double get_mid_offset_y_max() const;
	void set_mid_scale_x_min(double p_v);
	double get_mid_scale_x_min() const;
	void set_mid_scale_x_max(double p_v);
	double get_mid_scale_x_max() const;
	void set_mid_scale_y_min(double p_v);
	double get_mid_scale_y_min() const;
	void set_mid_scale_y_max(double p_v);
	double get_mid_scale_y_max() const;
	void set_mid_rot_x(double p_v);
	double get_mid_rot_x() const;
	void set_mid_rot_y(double p_v);
	double get_mid_rot_y() const;
	void set_mid_rot_z(double p_v);
	double get_mid_rot_z() const;
	void set_mid_orient_to_move(bool p_v);
	bool get_mid_orient_to_move() const;

	void set_end_target_type(int32_t p_v);
	int32_t get_end_target_type() const;
	void set_end_anchor_pos(int32_t p_v);
	int32_t get_end_anchor_pos() const;
	void set_end_offset_x_min(double p_v);
	double get_end_offset_x_min() const;
	void set_end_offset_x_max(double p_v);
	double get_end_offset_x_max() const;
	void set_end_offset_y_min(double p_v);
	double get_end_offset_y_min() const;
	void set_end_offset_y_max(double p_v);
	double get_end_offset_y_max() const;
	void set_end_scale_x_min(double p_v);
	double get_end_scale_x_min() const;
	void set_end_scale_x_max(double p_v);
	double get_end_scale_x_max() const;
	void set_end_scale_y_min(double p_v);
	double get_end_scale_y_min() const;
	void set_end_scale_y_max(double p_v);
	double get_end_scale_y_max() const;
	void set_end_rot_x(double p_v);
	double get_end_rot_x() const;
	void set_end_rot_y(double p_v);
	double get_end_rot_y() const;
	void set_end_rot_z(double p_v);
	double get_end_rot_z() const;
	void set_end_orient_to_move(bool p_v);
	bool get_end_orient_to_move() const;

	void set_curve_offset_x_min(double p_v);
	double get_curve_offset_x_min() const;
	void set_curve_offset_x_max(double p_v);
	double get_curve_offset_x_max() const;
	void set_curve_offset_y_min(double p_v);
	double get_curve_offset_y_min() const;
	void set_curve_offset_y_max(double p_v);
	double get_curve_offset_y_max() const;
	void set_curve_offset_2_x_min(double p_v);
	double get_curve_offset_2_x_min() const;
	void set_curve_offset_2_x_max(double p_v);
	double get_curve_offset_2_x_max() const;
	void set_curve_offset_2_y_min(double p_v);
	double get_curve_offset_2_y_min() const;
	void set_curve_offset_2_y_max(double p_v);
	double get_curve_offset_2_y_max() const;

	void set_se_entries(const godot::TypedArray<AnimationSeEntry> &p_entries);
	godot::TypedArray<AnimationSeEntry> get_se_entries() const;

	void set_on_end_part_id(const godot::String &p_id);
	godot::String get_on_end_part_id() const;

	void set_end_lead_frames(int32_t p_frames);
	int32_t get_end_lead_frames() const;
};

// 全アニメーションパーツを管理するデータベース Resource (animation_part_database.tres)
class AnimationPartDatabase : public godot::Resource {
	GDCLASS(AnimationPartDatabase, godot::Resource)

private:
	godot::TypedArray<AnimationPartData> parts;

protected:
	static void _bind_methods();

public:
	AnimationPartDatabase() = default;
	~AnimationPartDatabase() override = default;

	void set_parts(const godot::TypedArray<AnimationPartData> &p_parts);
	godot::TypedArray<AnimationPartData> get_parts() const;

	godot::Ref<AnimationPartData> get_part_by_id(const godot::String &p_part_id) const;
};

// アニメーションセット1件の定義（複数パーツをまとめて1演出として再生）
class AnimationSetData : public godot::Resource {
	GDCLASS(AnimationSetData, godot::Resource)

private:
	godot::String set_id = "anim_set_1";
	godot::String display_name = godot::String::utf8("新規アニメセット");
	godot::PackedStringArray initial_part_ids;
	godot::PackedStringArray per_target_part_ids;
	int32_t next_set_wait_frames = 0;

protected:
	static void _bind_methods();

public:
	AnimationSetData() = default;
	~AnimationSetData() override = default;

	void set_set_id(const godot::String &p_id);
	godot::String get_set_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_initial_part_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_initial_part_ids() const;

	void set_per_target_part_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_per_target_part_ids() const;

	void set_next_set_wait_frames(int32_t p_frames);
	int32_t get_next_set_wait_frames() const;
};

// 全アニメーションセットを管理するデータベース Resource (animation_set_database.tres)
class AnimationSetDatabase : public godot::Resource {
	GDCLASS(AnimationSetDatabase, godot::Resource)

private:
	godot::TypedArray<AnimationSetData> sets;

protected:
	static void _bind_methods();

public:
	AnimationSetDatabase() = default;
	~AnimationSetDatabase() override = default;

	void set_sets(const godot::TypedArray<AnimationSetData> &p_sets);
	godot::TypedArray<AnimationSetData> get_sets() const;

	godot::Ref<AnimationSetData> get_set_by_id(const godot::String &p_set_id) const;
};

} // namespace hrpg

#endif // HRPG_ANIMATION_DATABASE_H
