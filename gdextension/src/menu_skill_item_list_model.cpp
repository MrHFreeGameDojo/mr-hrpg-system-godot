#include "menu_skill_item_list_model.h"

#include <algorithm>
#include <cstdio>
#include <vector>

#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>

#include "battle_action.h"
#include "battle_types.h"
#include "item_cost_entry.h"

namespace hrpg {

namespace {

godot::String format_tp_1dp(double p_val) {
	char buf[64];
	std::snprintf(buf, sizeof(buf), "%.1f", p_val);
	return godot::String(buf);
}

godot::String resolve_int_var_display_name(
		const godot::Ref<IntVarNameDatabase> &p_db,
		const godot::String &p_key) {
	if (p_key.is_empty()) {
		return godot::String();
	}
	if (p_db.is_valid()) {
		const godot::String name = p_db->get_display_name_by_id(p_key);
		if (!name.is_empty()) {
			return name;
		}
	}
	return p_key;
}

} // namespace

void MenuSkillItemListModel::_bind_methods() {
	using namespace godot;

	ClassDB::bind_static_method("MenuSkillItemListModel", D_METHOD("is_ally_target_scope", "scope"), &MenuSkillItemListModel::is_ally_target_scope);
	ClassDB::bind_static_method("MenuSkillItemListModel", D_METHOD("is_all_ally_scope", "scope"), &MenuSkillItemListModel::is_all_ally_scope);
	ClassDB::bind_static_method("MenuSkillItemListModel", D_METHOD("is_skill_visible_on_map", "member", "skill", "cond_db", "tag_cond_db", "flags"), &MenuSkillItemListModel::is_skill_visible_on_map);
	ClassDB::bind_static_method("MenuSkillItemListModel", D_METHOD("can_use_item_on_map", "item"), &MenuSkillItemListModel::can_use_item_on_map);
	ClassDB::bind_static_method("MenuSkillItemListModel", D_METHOD("can_use_skill_on_map", "skill"), &MenuSkillItemListModel::can_use_skill_on_map);
	ClassDB::bind_static_method("MenuSkillItemListModel", D_METHOD("evaluate_map_skill_costs", "user", "skill", "gold", "int_vars", "inventory_items", "skill_db", "int_var_name_db"), &MenuSkillItemListModel::evaluate_map_skill_costs);

	ClassDB::bind_method(D_METHOD("build_map_item_entries", "skill_db", "inventory_items"), &MenuSkillItemListModel::build_map_item_entries);
	ClassDB::bind_method(D_METHOD("build_map_skill_entries", "member", "skill_db", "gold", "flags", "int_vars", "inventory_items", "cond_db", "tag_cond_db", "int_var_name_db"), &MenuSkillItemListModel::build_map_skill_entries);

	ClassDB::bind_method(D_METHOD("set_entries", "entries"), &MenuSkillItemListModel::set_entries);
	ClassDB::bind_method(D_METHOD("get_entries"), &MenuSkillItemListModel::get_entries);
	ClassDB::bind_method(D_METHOD("clear"), &MenuSkillItemListModel::clear);

	ClassDB::bind_method(D_METHOD("set_items_per_page", "per_page"), &MenuSkillItemListModel::set_items_per_page);
	ClassDB::bind_method(D_METHOD("get_items_per_page"), &MenuSkillItemListModel::get_items_per_page);

	ClassDB::bind_method(D_METHOD("get_total_count"), &MenuSkillItemListModel::get_total_count);
	ClassDB::bind_method(D_METHOD("get_total_pages"), &MenuSkillItemListModel::get_total_pages);

	ClassDB::bind_method(D_METHOD("set_current_page", "page"), &MenuSkillItemListModel::set_current_page);
	ClassDB::bind_method(D_METHOD("get_current_page"), &MenuSkillItemListModel::get_current_page);
	ClassDB::bind_method(D_METHOD("change_page", "delta"), &MenuSkillItemListModel::change_page);
	ClassDB::bind_method(D_METHOD("can_go_prev_page"), &MenuSkillItemListModel::can_go_prev_page);
	ClassDB::bind_method(D_METHOD("can_go_next_page"), &MenuSkillItemListModel::can_go_next_page);
	ClassDB::bind_method(D_METHOD("get_page_label_text"), &MenuSkillItemListModel::get_page_label_text);

	ClassDB::bind_method(D_METHOD("get_current_page_entry_count"), &MenuSkillItemListModel::get_current_page_entry_count);
	ClassDB::bind_method(D_METHOD("get_current_page_entries"), &MenuSkillItemListModel::get_current_page_entries);
	ClassDB::bind_method(D_METHOD("get_entry_at_slot", "slot"), &MenuSkillItemListModel::get_entry_at_slot);
	ClassDB::bind_method(D_METHOD("get_entry_at_global_index", "index"), &MenuSkillItemListModel::get_entry_at_global_index);

	ClassDB::bind_method(D_METHOD("set_cursor_slot", "slot"), &MenuSkillItemListModel::set_cursor_slot);
	ClassDB::bind_method(D_METHOD("get_cursor_slot"), &MenuSkillItemListModel::get_cursor_slot);
	ClassDB::bind_method(D_METHOD("get_selected_global_index"), &MenuSkillItemListModel::get_selected_global_index);
	ClassDB::bind_method(D_METHOD("get_selected_entry"), &MenuSkillItemListModel::get_selected_entry);
	ClassDB::bind_method(D_METHOD("get_selected_description"), &MenuSkillItemListModel::get_selected_description);

	ClassDB::bind_method(D_METHOD("select_entry_by_id", "id"), &MenuSkillItemListModel::select_entry_by_id);
	ClassDB::bind_method(D_METHOD("select_entry_by_global_index", "index"), &MenuSkillItemListModel::select_entry_by_global_index);
	ClassDB::bind_method(D_METHOD("clamp_page_and_cursor"), &MenuSkillItemListModel::clamp_page_and_cursor);
	ClassDB::bind_method(D_METHOD("reset_navigation"), &MenuSkillItemListModel::reset_navigation);
}

bool MenuSkillItemListModel::is_ally_target_scope(int32_t p_scope) {
	return p_scope == TARGET_SCOPE_SINGLE_ALLY
			|| p_scope == TARGET_SCOPE_ALL_ALLIES
			|| p_scope == TARGET_SCOPE_SELF
			|| p_scope == TARGET_SCOPE_RANDOM_ALLY
			|| p_scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF
			|| p_scope == TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF;
}

bool MenuSkillItemListModel::is_all_ally_scope(int32_t p_scope) {
	return p_scope == TARGET_SCOPE_ALL_ALLIES
			|| p_scope == TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF;
}

bool MenuSkillItemListModel::is_skill_visible_on_map(
		const godot::Ref<BattlerState> &p_member,
		const godot::Ref<SkillData> &p_skill,
		const godot::Ref<ConditionDatabase> &p_cond_db,
		const godot::Ref<TagConditionDatabase> &p_tag_cond_db,
		const godot::Dictionary &p_flags) {
	if (!p_skill.is_valid()) {
		return false;
	}
	if (p_skill->get_action_type() == ACTION_TYPE_PASSIVE) {
		return !p_skill->get_is_hidden();
	}
	if (p_skill->get_usable_in_test_only()) {
		return false;
	}
	const godot::String disp_cond_id = p_skill->get_display_condition_id();
	if (!disp_cond_id.is_empty() && p_cond_db.is_valid() && p_member.is_valid()) {
		const godot::Dictionary *flags_ptr = p_flags.is_empty() ? nullptr : &p_flags;
		if (!p_cond_db->evaluate_condition_raw(
					disp_cond_id,
					p_member.ptr(),
					1,
					p_tag_cond_db,
					p_skill->get_skill_tags(),
					flags_ptr)) {
			return false;
		}
	}
	return true;
}

bool MenuSkillItemListModel::can_use_item_on_map(const godot::Ref<SkillData> &p_item) {
	if (!p_item.is_valid() || p_item->get_action_type() != ACTION_TYPE_ITEM) {
		return false;
	}
	if (p_item->get_usable_in_test_only() || !p_item->get_usable_on_map()) {
		return false;
	}
	if (!p_item->get_map_common_event_id().strip_edges().is_empty()) {
		return true;
	}
	if (!is_ally_target_scope(p_item->get_target_scope())) {
		return false;
	}
	const bool has_encounter_mod = (p_item->get_encounter_rate_modifier() != 0.0 && p_item->get_encounter_rate_modifier_steps() > 0);
	return has_encounter_mod
			|| p_item->get_base_power() > 0
			|| p_item->get_mp_base_power() > 0
			|| p_item->get_tp_base_power() > 0
			|| !p_item->get_hp_damage_script().strip_edges().is_empty()
			|| !p_item->get_mp_damage_script().strip_edges().is_empty()
			|| !p_item->get_tp_damage_script().strip_edges().is_empty()
			|| p_item->get_hp_damage_consumed_gold_multiplier() > 0.0
			|| p_item->get_hp_damage_consumed_var_multiplier() > 0.0
			|| p_item->get_mp_damage_consumed_gold_multiplier() > 0.0
			|| p_item->get_mp_damage_consumed_var_multiplier() > 0.0
			|| p_item->get_tp_damage_consumed_gold_multiplier() > 0.0
			|| p_item->get_tp_damage_consumed_var_multiplier() > 0.0
			|| p_item->get_revive_target()
			|| !p_item->get_status_removes().is_empty()
			|| !p_item->get_learn_skill_ids().is_empty()
			|| !p_item->get_stat_change_entries().is_empty();
}

bool MenuSkillItemListModel::can_use_skill_on_map(const godot::Ref<SkillData> &p_skill) {
	if (!p_skill.is_valid()) {
		return false;
	}
	const int32_t action_type = p_skill->get_action_type();
	if (action_type == ACTION_TYPE_PASSIVE) {
		return false;
	}
	if (p_skill->get_is_map_teleport_skill() || p_skill->get_is_map_escape_skill()) {
		return true;
	}
	if (p_skill->get_usable_in_test_only() || !p_skill->get_usable_on_map()) {
		return false;
	}
	// 移動時コモンイベントが設定されているスキルはマップ上で使用可能
	if (!p_skill->get_map_common_event_id().strip_edges().is_empty()) {
		return true;
	}
	// エンカウント率操作スキルはマップ専用効果のため、味方対象・非パッシブであれば使用可能
	if (p_skill->get_encounter_rate_modifier() != 0.0 && p_skill->get_encounter_rate_modifier_steps() > 0) {
		return true;
	}
	if (!is_ally_target_scope(p_skill->get_target_scope())) {
		return false;
	}
	if (action_type == ACTION_TYPE_HEAL) {
		return true;
	}
	if (action_type == ACTION_TYPE_BUFF_DEBUFF && !p_skill->get_status_removes().is_empty()) {
		return true;
	}
	return false;
}

godot::Dictionary MenuSkillItemListModel::evaluate_map_skill_costs(
		const godot::Ref<BattlerState> &p_user,
		const godot::Ref<SkillData> &p_skill,
		int32_t p_gold,
		const godot::Dictionary &p_int_vars,
		const godot::Dictionary &p_inventory_items,
		const godot::Ref<SkillDatabase> &p_skill_db,
		const godot::Ref<IntVarNameDatabase> &p_int_var_name_db) {
	godot::Dictionary result;
	if (!p_user.is_valid() || !p_skill.is_valid()) {
		result["ok"] = false;
		result["reason"] = godot::String::utf8("使用者またはスキルが不正です。");
		return result;
	}

	const int32_t hp_cost = p_user->get_effective_skill_hp_cost(p_skill);
	const int32_t mp_cost = p_user->get_effective_skill_mp_cost(p_skill);
	const double tp_cost = p_user->get_effective_skill_tp_cost(p_skill);
	const int32_t gold_cost = p_user->get_effective_skill_gold_cost(p_skill, p_gold);
	const godot::String var_cost_key = p_skill->get_var_cost_key();
	const int64_t cur_var = (!var_cost_key.is_empty() && p_int_vars.has(var_cost_key))
			? static_cast<int64_t>(p_int_vars[var_cost_key])
			: 0;
	const int64_t var_cost = !var_cost_key.is_empty()
			? p_user->get_effective_skill_var_cost(p_skill, cur_var)
			: 0;

	result["hp_cost"] = hp_cost;
	result["mp_cost"] = mp_cost;
	result["tp_cost"] = tp_cost;
	result["gold_cost"] = gold_cost;
	result["var_cost_key"] = var_cost_key;
	result["var_cost"] = var_cost;

	if (hp_cost > 0 && p_user->get_current_hp() <= hp_cost) {
		result["ok"] = false;
		result["reason"] = godot::String::utf8("HPが不足しています（必要HP: ")
				+ godot::String::num_int64(hp_cost + 1)
				+ godot::String::utf8(" 以上）。");
		return result;
	}
	if (!p_user->can_pay_cost(mp_cost, tp_cost)) {
		result["ok"] = false;
		result["reason"] = godot::String::utf8("MP または TP が足りません（必要: MP ")
				+ godot::String::num_int64(mp_cost)
				+ godot::String::utf8(" / TP ")
				+ format_tp_1dp(tp_cost)
				+ godot::String::utf8("）。");
		return result;
	}
	if (gold_cost > 0 && p_gold < gold_cost) {
		result["ok"] = false;
		result["reason"] = godot::String::utf8("所持金が不足しています（必要: ")
				+ godot::String::num_int64(gold_cost)
				+ godot::String::utf8(" G / 所持: ")
				+ godot::String::num_int64(p_gold)
				+ godot::String::utf8(" G）。");
		return result;
	}
	if (!var_cost_key.is_empty() && cur_var < var_cost) {
		const godot::String vname = resolve_int_var_display_name(p_int_var_name_db, var_cost_key);
		result["ok"] = false;
		result["reason"] = godot::String::utf8("「")
				+ vname
				+ godot::String::utf8("」が不足しています（必要: ")
				+ godot::String::num_int64(var_cost)
				+ godot::String::utf8(" / 現在: ")
				+ godot::String::num_int64(cur_var)
				+ godot::String::utf8("）。");
		return result;
	}

	const godot::TypedArray<ItemCostEntry> item_costs = p_skill->get_item_costs();
	for (int64_t i = 0; i < item_costs.size(); ++i) {
		const godot::Ref<ItemCostEntry> entry = item_costs[i];
		if (!entry.is_valid() || entry->get_item_id().is_empty() || entry->get_count() <= 0) {
			continue;
		}
		const godot::String iid = entry->get_item_id();
		const int32_t have = p_inventory_items.has(iid)
				? std::max<int32_t>(0, static_cast<int32_t>(p_inventory_items[iid]))
				: 0;
		if (have < entry->get_count()) {
			godot::String iname = iid;
			if (p_skill_db.is_valid()) {
				const godot::Ref<SkillData> req_item = p_skill_db->get_skill_by_id(iid);
				if (req_item.is_valid() && !req_item->get_display_name().is_empty()) {
					iname = req_item->get_display_name();
				}
			}
			result["ok"] = false;
			result["reason"] = godot::String::utf8("消費アイテム「")
					+ iname
					+ godot::String::utf8("」が不足しています（必要: ")
					+ godot::String::num_int64(entry->get_count())
					+ godot::String::utf8("）。");
			return result;
		}
	}

	result["ok"] = true;
	result["reason"] = godot::String();
	return result;
}

void MenuSkillItemListModel::build_map_item_entries(
		const godot::Ref<SkillDatabase> &p_skill_db,
		const godot::Dictionary &p_inventory_items) {
	entries.clear();

	const godot::Array raw_keys = p_inventory_items.keys();
	std::vector<godot::String> item_ids;
	item_ids.reserve(static_cast<size_t>(raw_keys.size()));
	for (int64_t i = 0; i < raw_keys.size(); ++i) {
		const godot::String iid = godot::String(raw_keys[i]);
		if (iid.is_empty()) {
			continue;
		}
		const int32_t cnt = static_cast<int32_t>(p_inventory_items[raw_keys[i]]);
		if (cnt <= 0) {
			continue;
		}
		item_ids.push_back(iid);
	}
	std::sort(item_ids.begin(), item_ids.end());

	for (const godot::String &iid : item_ids) {
		const int32_t cnt = static_cast<int32_t>(p_inventory_items[iid]);
		const godot::Ref<SkillData> sk = p_skill_db.is_valid()
				? p_skill_db->get_skill_by_id(iid)
				: godot::Ref<SkillData>();
		const godot::String dname = (sk.is_valid() && !sk->get_display_name().is_empty())
				? sk->get_display_name()
				: iid;
		const bool usable = can_use_item_on_map(sk);
		const godot::String suffix = usable ? godot::String() : godot::String::utf8(" [戦闘専用]");
		const godot::String label_text = dname + godot::String::utf8("  ×") + godot::String::num_int64(cnt) + suffix;

		godot::Dictionary dict;
		dict["id"] = iid;
		dict["skill"] = sk;
		dict["display_name"] = dname;
		dict["label_text"] = label_text;
		dict["description"] = sk.is_valid() ? sk->get_description() : godot::String();
		dict["icon_set_id"] = sk.is_valid() ? sk->get_icon_set_id() : -1;
		dict["icon_pattern_index"] = sk.is_valid() ? sk->get_icon_pattern_index() : 0;
		dict["count"] = cnt;
		dict["can_use"] = usable;
		dict["disabled_reason"] = usable
				? godot::String()
				: godot::String::utf8("※ このアイテムは戦闘中のみ使用できます。");
		entries.push_back(dict);
	}

	clamp_page_and_cursor();
}

void MenuSkillItemListModel::build_map_skill_entries(
		const godot::Ref<BattlerState> &p_member,
		const godot::Ref<SkillDatabase> &p_skill_db,
		int32_t p_gold,
		const godot::Dictionary &p_flags,
		const godot::Dictionary &p_int_vars,
		const godot::Dictionary &p_inventory_items,
		const godot::Ref<ConditionDatabase> &p_cond_db,
		const godot::Ref<TagConditionDatabase> &p_tag_cond_db,
		const godot::Ref<IntVarNameDatabase> &p_int_var_name_db) {
	entries.clear();
	if (!p_member.is_valid()) {
		clamp_page_and_cursor();
		return;
	}

	const godot::TypedArray<SkillData> member_skills = p_member->get_skills();
	for (int64_t i = 0; i < member_skills.size(); ++i) {
		const godot::Ref<SkillData> sk = member_skills[i];
		if (!sk.is_valid() || sk->get_action_type() == ACTION_TYPE_ITEM) {
			continue;
		}
		if (!is_skill_visible_on_map(p_member, sk, p_cond_db, p_tag_cond_db, p_flags)) {
			continue;
		}

		const int32_t hp_c = p_member->get_effective_skill_hp_cost(sk);
		const int32_t mp_c = p_member->get_effective_skill_mp_cost(sk);
		const double tp_c = p_member->get_effective_skill_tp_cost(sk);
		const int32_t gold_c = p_member->get_effective_skill_gold_cost(sk, p_gold);
		const godot::String var_k = sk->get_var_cost_key();
		const int64_t cur_var = (!var_k.is_empty() && p_int_vars.has(var_k))
				? static_cast<int64_t>(p_int_vars[var_k])
				: 0;
		const int64_t var_c = !var_k.is_empty()
				? p_member->get_effective_skill_var_cost(sk, cur_var)
				: 0;

		godot::PackedStringArray cost_parts;
		if (hp_c > 0) {
			cost_parts.push_back(godot::String("HP:") + godot::String::num_int64(hp_c));
		}
		if (mp_c > 0) {
			cost_parts.push_back(godot::String("MP:") + godot::String::num_int64(mp_c));
		}
		if (tp_c > 0.0) {
			cost_parts.push_back(godot::String("TP:") + format_tp_1dp(tp_c));
		}
		if (gold_c > 0) {
			cost_parts.push_back(godot::String::num_int64(gold_c) + godot::String("G"));
		}
		if (!var_k.is_empty() && var_c > 0) {
			cost_parts.push_back(resolve_int_var_display_name(p_int_var_name_db, var_k)
					+ godot::String(":") + godot::String::num_int64(var_c));
		}
		if (!sk->get_item_costs().is_empty()) {
			cost_parts.push_back(godot::String::utf8("ｱｲﾃﾑ:")
					+ godot::String::num_int64(sk->get_item_costs().size())
					+ godot::String::utf8("種"));
		}

		godot::String cost_str;
		if (!cost_parts.is_empty()) {
			cost_str = godot::String(" [") + godot::String("/").join(cost_parts) + godot::String("]");
		}

		const bool is_passive = (sk->get_action_type() == ACTION_TYPE_PASSIVE);
		const bool usable_on_map = can_use_skill_on_map(sk);
		godot::String tag;
		if (is_passive) {
			tag = godot::String::utf8(" (パッシブ)");
		} else if (usable_on_map) {
			tag = godot::String::utf8(" ★使用可");
		} else {
			tag = godot::String::utf8(" [戦闘専用]");
		}

		const godot::Dictionary cost_info = evaluate_map_skill_costs(
				p_member,
				sk,
				p_gold,
				p_int_vars,
				p_inventory_items,
				p_skill_db,
				p_int_var_name_db);
		const bool can_pay = static_cast<bool>(cost_info.get("ok", false));
		const bool can_use = p_member->is_alive() && usable_on_map && can_pay;

		godot::String disabled_reason;
		if (!usable_on_map) {
			disabled_reason = godot::String::utf8("※ このスキルは戦闘中のみ発動します（パッシブは常時有効）。");
		} else if (!p_member->is_alive()) {
			disabled_reason = p_member->get_display_name()
					+ godot::String::utf8(" は戦闘不能のためスキルを使えません。");
		} else if (!can_pay) {
			disabled_reason = godot::String(cost_info.get("reason", ""));
		}

		const godot::String label_text = sk->get_display_name() + cost_str + tag;

		godot::Dictionary dict;
		dict["id"] = sk->get_skill_id();
		dict["skill"] = sk;
		dict["display_name"] = sk->get_display_name();
		dict["label_text"] = label_text;
		dict["description"] = sk->get_description();
		dict["icon_set_id"] = sk->get_icon_set_id();
		dict["icon_pattern_index"] = sk->get_icon_pattern_index();
		dict["can_use"] = can_use;
		dict["usable_on_map"] = usable_on_map;
		dict["disabled_reason"] = disabled_reason;
		dict["cost_info"] = cost_info;
		entries.push_back(dict);
	}

	clamp_page_and_cursor();
}

void MenuSkillItemListModel::set_entries(const godot::TypedArray<godot::Dictionary> &p_entries) {
	entries = p_entries;
	clamp_page_and_cursor();
}

godot::TypedArray<godot::Dictionary> MenuSkillItemListModel::get_entries() const {
	return entries;
}

void MenuSkillItemListModel::clear() {
	entries.clear();
	current_page = 0;
	cursor_slot = -1;
}

void MenuSkillItemListModel::set_items_per_page(int32_t p_per_page) {
	const int32_t clamped = std::max<int32_t>(1, p_per_page);
	if (items_per_page == clamped) {
		return;
	}
	const int32_t prev_global = get_selected_global_index();
	items_per_page = clamped;
	if (prev_global >= 0 && prev_global < static_cast<int32_t>(entries.size())) {
		current_page = prev_global / items_per_page;
		cursor_slot = prev_global % items_per_page;
	}
	clamp_page_and_cursor();
}

int32_t MenuSkillItemListModel::get_items_per_page() const {
	return items_per_page;
}

int32_t MenuSkillItemListModel::get_total_count() const {
	return static_cast<int32_t>(entries.size());
}

int32_t MenuSkillItemListModel::get_total_pages() const {
	const int32_t total = get_total_count();
	if (total <= 0) {
		return 1;
	}
	return std::max<int32_t>(1, (total + items_per_page - 1) / items_per_page);
}

void MenuSkillItemListModel::set_current_page(int32_t p_page) {
	current_page = p_page;
	clamp_page_and_cursor();
}

int32_t MenuSkillItemListModel::get_current_page() const {
	return current_page;
}

bool MenuSkillItemListModel::change_page(int32_t p_delta) {
	const int32_t total_pages = get_total_pages();
	const int32_t next_page = std::clamp<int32_t>(current_page + p_delta, 0, total_pages - 1);
	if (next_page == current_page) {
		return false;
	}
	current_page = next_page;
	clamp_page_and_cursor();
	return true;
}

bool MenuSkillItemListModel::can_go_prev_page() const {
	return current_page > 0;
}

bool MenuSkillItemListModel::can_go_next_page() const {
	return current_page < (get_total_pages() - 1);
}

godot::String MenuSkillItemListModel::get_page_label_text() const {
	return godot::String::num_int64(current_page + 1)
			+ godot::String(" / ")
			+ godot::String::num_int64(get_total_pages());
}

int32_t MenuSkillItemListModel::get_current_page_entry_count() const {
	const int32_t total = get_total_count();
	const int32_t start_idx = current_page * items_per_page;
	if (start_idx < 0 || start_idx >= total) {
		return 0;
	}
	return std::min<int32_t>(items_per_page, total - start_idx);
}

godot::TypedArray<godot::Dictionary> MenuSkillItemListModel::get_current_page_entries() const {
	godot::TypedArray<godot::Dictionary> out;
	const int32_t start_idx = current_page * items_per_page;
	const int32_t page_count = get_current_page_entry_count();
	for (int32_t i = 0; i < page_count; ++i) {
		out.push_back(entries[start_idx + i]);
	}
	return out;
}

godot::Dictionary MenuSkillItemListModel::get_entry_at_slot(int32_t p_slot) const {
	const int32_t page_count = get_current_page_entry_count();
	if (p_slot < 0 || p_slot >= page_count) {
		return godot::Dictionary();
	}
	const int32_t global_idx = current_page * items_per_page + p_slot;
	if (global_idx < 0 || global_idx >= get_total_count()) {
		return godot::Dictionary();
	}
	return entries[global_idx];
}

godot::Dictionary MenuSkillItemListModel::get_entry_at_global_index(int32_t p_index) const {
	if (p_index < 0 || p_index >= get_total_count()) {
		return godot::Dictionary();
	}
	return entries[p_index];
}

void MenuSkillItemListModel::set_cursor_slot(int32_t p_slot) {
	const int32_t page_count = get_current_page_entry_count();
	if (p_slot < 0 || p_slot >= page_count) {
		cursor_slot = -1;
	} else {
		cursor_slot = p_slot;
	}
}

int32_t MenuSkillItemListModel::get_cursor_slot() const {
	return cursor_slot;
}

int32_t MenuSkillItemListModel::get_selected_global_index() const {
	const int32_t page_count = get_current_page_entry_count();
	if (cursor_slot < 0 || cursor_slot >= page_count) {
		return -1;
	}
	return current_page * items_per_page + cursor_slot;
}

godot::Dictionary MenuSkillItemListModel::get_selected_entry() const {
	return get_entry_at_slot(cursor_slot);
}

godot::String MenuSkillItemListModel::get_selected_description() const {
	const godot::Dictionary entry = get_selected_entry();
	if (entry.is_empty()) {
		return godot::String();
	}
	return godot::String(entry.get("description", ""));
}

bool MenuSkillItemListModel::select_entry_by_id(const godot::String &p_id) {
	if (p_id.is_empty()) {
		return false;
	}
	const int32_t total = get_total_count();
	for (int32_t i = 0; i < total; ++i) {
		const godot::Dictionary entry = entries[i];
		if (godot::String(entry.get("id", "")) == p_id) {
			current_page = i / items_per_page;
			cursor_slot = i % items_per_page;
			clamp_page_and_cursor();
			return true;
		}
	}
	return false;
}

bool MenuSkillItemListModel::select_entry_by_global_index(int32_t p_index) {
	const int32_t total = get_total_count();
	if (p_index < 0 || p_index >= total) {
		return false;
	}
	current_page = p_index / items_per_page;
	cursor_slot = p_index % items_per_page;
	clamp_page_and_cursor();
	return true;
}

void MenuSkillItemListModel::clamp_page_and_cursor() {
	const int32_t total_pages = get_total_pages();
	current_page = std::clamp<int32_t>(current_page, 0, total_pages - 1);
	const int32_t page_count = get_current_page_entry_count();
	if (page_count <= 0) {
		cursor_slot = -1;
	} else if (cursor_slot >= page_count) {
		cursor_slot = page_count - 1;
	} else if (cursor_slot < -1) {
		cursor_slot = -1;
	}
}

void MenuSkillItemListModel::reset_navigation() {
	current_page = 0;
	cursor_slot = -1;
}

} // namespace hrpg
