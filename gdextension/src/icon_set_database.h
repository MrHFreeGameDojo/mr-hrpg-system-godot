#ifndef HRPG_ICON_SET_DATABASE_H
#define HRPG_ICON_SET_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// アイコンシート1件分の定義（ID・表示名・画像パス・縦横分割数）
class IconSetData : public godot::Resource {
	GDCLASS(IconSetData, godot::Resource)

private:
	int32_t icon_set_id = 0;
	godot::String display_name = godot::String::utf8("新規アイコン設定");
	godot::String image_path;
	int32_t h_frames = 1;
	int32_t v_frames = 1;

protected:
	static void _bind_methods();

public:
	IconSetData() = default;
	~IconSetData() override = default;

	void set_icon_set_id(int32_t p_id);
	int32_t get_icon_set_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_image_path(const godot::String &p_path);
	godot::String get_image_path() const;

	void set_h_frames(int32_t p_frames);
	int32_t get_h_frames() const;

	void set_v_frames(int32_t p_frames);
	int32_t get_v_frames() const;

	int32_t get_total_frames() const;
	bool is_valid_pattern_index(int32_t p_index) const;
};

// 全アイコン設定を単一ファイル (icon_set_database.tres) で管理するデータベース Resource
class IconSetDatabase : public godot::Resource {
	GDCLASS(IconSetDatabase, godot::Resource)

private:
	godot::TypedArray<IconSetData> icon_sets;

protected:
	static void _bind_methods();

public:
	IconSetDatabase() = default;
	~IconSetDatabase() override = default;

	void set_icon_sets(const godot::TypedArray<IconSetData> &p_icon_sets);
	godot::TypedArray<IconSetData> get_icon_sets() const;

	godot::Ref<IconSetData> get_icon_set_by_id(int32_t p_icon_set_id) const;
	int32_t get_next_icon_set_id() const;
	bool is_valid_icon_ref(int32_t p_icon_set_id, int32_t p_pattern_index) const;
};

} // namespace hrpg

#endif // HRPG_ICON_SET_DATABASE_H
