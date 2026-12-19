#ifndef HRPG_MENU_SKILL_ITEM_LIST_MODEL_H
#define HRPG_MENU_SKILL_ITEM_LIST_MODEL_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battler_state.h"
#include "condition_database.h"
#include "named_variable_database.h"
#include "skill_data.h"
#include "skill_database.h"

namespace hrpg {

// メニュー画面および共通スキル/アイテム一覧のデータ管理・フィルタ・コスト判定・
// ページング状態（現在ページ・総ページ数・カーソル位置・表示スライス）を統括する C++ クラス。
// 表示・レイアウト・入力UIは GDScript 側へ分離する。
class MenuSkillItemListModel : public godot::RefCounted {
	GDCLASS(MenuSkillItemListModel, godot::RefCounted)

private:
	godot::TypedArray<godot::Dictionary> entries;
	int32_t items_per_page = 10;
	int32_t current_page = 0;
	int32_t cursor_slot = -1;

protected:
	static void _bind_methods();

public:
	MenuSkillItemListModel() = default;
	~MenuSkillItemListModel() override = default;

	// マップメニュー向け静的判定・コスト評価ヘルパ
	static bool is_ally_target_scope(int32_t p_scope);
	static bool is_all_ally_scope(int32_t p_scope);
	static bool is_skill_visible_on_map(
			const godot::Ref<BattlerState> &p_member,
			const godot::Ref<SkillData> &p_skill,
			const godot::Ref<ConditionDatabase> &p_cond_db,
			const godot::Ref<TagConditionDatabase> &p_tag_cond_db,
			const godot::Dictionary &p_flags);
	static bool can_use_item_on_map(const godot::Ref<SkillData> &p_item);
	static bool can_use_skill_on_map(const godot::Ref<SkillData> &p_skill);
	static godot::Dictionary evaluate_map_skill_costs(
			const godot::Ref<BattlerState> &p_user,
			const godot::Ref<SkillData> &p_skill,
			int32_t p_gold,
			const godot::Dictionary &p_int_vars,
			const godot::Dictionary &p_inventory_items,
			const godot::Ref<SkillDatabase> &p_skill_db,
			const godot::Ref<IntVarNameDatabase> &p_int_var_name_db);

	// マップメニュー用の一覧データ構築
	void build_map_item_entries(
			const godot::Ref<SkillDatabase> &p_skill_db,
			const godot::Dictionary &p_inventory_items);
	void build_map_skill_entries(
			const godot::Ref<BattlerState> &p_member,
			const godot::Ref<SkillDatabase> &p_skill_db,
			int32_t p_gold,
			const godot::Dictionary &p_flags,
			const godot::Dictionary &p_int_vars,
			const godot::Dictionary &p_inventory_items,
			const godot::Ref<ConditionDatabase> &p_cond_db,
			const godot::Ref<TagConditionDatabase> &p_tag_cond_db,
			const godot::Ref<IntVarNameDatabase> &p_int_var_name_db);

	// 汎用エントリ設定・取得
	void set_entries(const godot::TypedArray<godot::Dictionary> &p_entries);
	godot::TypedArray<godot::Dictionary> get_entries() const;
	void clear();

	// ページング・カーソル状態管理
	void set_items_per_page(int32_t p_per_page);
	int32_t get_items_per_page() const;

	int32_t get_total_count() const;
	int32_t get_total_pages() const;

	void set_current_page(int32_t p_page);
	int32_t get_current_page() const;
	bool change_page(int32_t p_delta);
	bool can_go_prev_page() const;
	bool can_go_next_page() const;
	godot::String get_page_label_text() const;

	int32_t get_current_page_entry_count() const;
	godot::TypedArray<godot::Dictionary> get_current_page_entries() const;
	godot::Dictionary get_entry_at_slot(int32_t p_slot) const;
	godot::Dictionary get_entry_at_global_index(int32_t p_index) const;

	void set_cursor_slot(int32_t p_slot);
	int32_t get_cursor_slot() const;
	int32_t get_selected_global_index() const;
	godot::Dictionary get_selected_entry() const;
	godot::String get_selected_description() const;

	bool select_entry_by_id(const godot::String &p_id);
	bool select_entry_by_global_index(int32_t p_index);
	void clamp_page_and_cursor();
	void reset_navigation();
};

} // namespace hrpg

#endif // HRPG_MENU_SKILL_ITEM_LIST_MODEL_H
