#ifndef HRPG_ELEMENT_DATABASE_H
#define HRPG_ELEMENT_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battle_types.h"

namespace hrpg {

// 1つの属性定義（炎・氷・雷・斬撃など）
class ElementData : public godot::Resource {
	GDCLASS(ElementData, godot::Resource)

private:
	godot::String element_id = "none";
	godot::String display_name = godot::String::utf8("無属性");
	bool is_hidden = false;
	int32_t element_type = ELEMENT_TYPE_OTHER_MAX;
	int32_t icon_set_id = -1;
	int32_t icon_pattern_index = 0;

protected:
	static void _bind_methods();

public:
	ElementData() = default;
	~ElementData() override = default;

	void set_element_id(const godot::String &p_id);
	godot::String get_element_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_is_hidden(bool p_hidden);
	bool get_is_hidden() const;

	void set_element_type(int32_t p_type);
	int32_t get_element_type() const;

	void set_icon_set_id(int32_t p_id);
	int32_t get_icon_set_id() const;

	void set_icon_pattern_index(int32_t p_index);
	int32_t get_icon_pattern_index() const;
};

// 全属性を単一ファイル (resources/defaultgame/data/database/element_database.tres) で管理するデータベース Resource
class ElementDatabase : public godot::Resource {
	GDCLASS(ElementDatabase, godot::Resource)

private:
	godot::TypedArray<ElementData> elements;

	// 耐性上限・下限設定（装備・パッシブ合算時点 / 最終計算後、それぞれ味方・敵別）
	double ally_equip_passive_max_resistance = 2.0;
	double ally_equip_passive_min_resistance = -2.0;
	double enemy_equip_passive_max_resistance = 2.0;
	double enemy_equip_passive_min_resistance = -2.0;
	double ally_final_max_resistance = 3.0;
	double ally_final_min_resistance = -3.0;
	double enemy_final_max_resistance = 3.0;
	double enemy_final_min_resistance = -3.0;
	// 吸収帯域と弱点デバフが共存した際の優先モード
	// false (デフォルト): 最大吸収値から弱点分を加減算後に再判定 / true: 吸収を絶対優先
	bool absorb_priority = false;

protected:
	static void _bind_methods();

public:
	ElementDatabase() = default;
	~ElementDatabase() override = default;

	void set_elements(const godot::TypedArray<ElementData> &p_elements);
	godot::TypedArray<ElementData> get_elements() const;

	void set_ally_equip_passive_max_resistance(double p_v);
	double get_ally_equip_passive_max_resistance() const;
	void set_ally_equip_passive_min_resistance(double p_v);
	double get_ally_equip_passive_min_resistance() const;
	void set_enemy_equip_passive_max_resistance(double p_v);
	double get_enemy_equip_passive_max_resistance() const;
	void set_enemy_equip_passive_min_resistance(double p_v);
	double get_enemy_equip_passive_min_resistance() const;
	void set_ally_final_max_resistance(double p_v);
	double get_ally_final_max_resistance() const;
	void set_ally_final_min_resistance(double p_v);
	double get_ally_final_min_resistance() const;
	void set_enemy_final_max_resistance(double p_v);
	double get_enemy_final_max_resistance() const;
	void set_enemy_final_min_resistance(double p_v);
	double get_enemy_final_min_resistance() const;
	void set_absorb_priority(bool p_priority);
	bool get_absorb_priority() const;

	double clamp_equip_passive_resistance(double p_resist, bool p_is_ally) const;
	double clamp_final_resistance(double p_resist, bool p_is_ally) const;
	int32_t get_element_type_by_id(const godot::String &p_element_id) const;

	godot::Ref<ElementData> get_element_by_id(const godot::String &p_element_id) const;
	godot::String get_element_display_name(const godot::String &p_element_id) const;
};

} // namespace hrpg

#endif // HRPG_ELEMENT_DATABASE_H
