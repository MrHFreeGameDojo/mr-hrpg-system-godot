#include "named_variable_database.h"

namespace hrpg {

namespace {

godot::Ref<NamedKeyData> find_named_entry(
		const godot::TypedArray<NamedKeyData> &p_entries,
		const godot::String &p_key_id) {
	for (int64_t i = 0; i < p_entries.size(); ++i) {
		const godot::Ref<NamedKeyData> entry = p_entries[i];
		if (entry.is_valid() && entry->get_key_id() == p_key_id) {
			return entry;
		}
	}
	return godot::Ref<NamedKeyData>();
}

godot::String resolve_named_display(
		const godot::TypedArray<NamedKeyData> &p_entries,
		const godot::String &p_key_id) {
	const godot::Ref<NamedKeyData> entry = find_named_entry(p_entries, p_key_id);
	if (entry.is_valid() && !entry->get_display_name().is_empty()) {
		return entry->get_display_name();
	}
	return p_key_id;
}

} // namespace

// ============================================================================
// NamedKeyData
// ============================================================================

void NamedKeyData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_key_id", "id"), &NamedKeyData::set_key_id);
	ClassDB::bind_method(D_METHOD("get_key_id"), &NamedKeyData::get_key_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "key_id"), "set_key_id", "get_key_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &NamedKeyData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &NamedKeyData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_description", "desc"), &NamedKeyData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &NamedKeyData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description"), "set_description", "get_description");

	ClassDB::bind_method(D_METHOD("set_reset_on_new_game_plus", "reset"), &NamedKeyData::set_reset_on_new_game_plus);
	ClassDB::bind_method(D_METHOD("get_reset_on_new_game_plus"), &NamedKeyData::get_reset_on_new_game_plus);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "reset_on_new_game_plus"), "set_reset_on_new_game_plus", "get_reset_on_new_game_plus");
}

void NamedKeyData::set_key_id(const godot::String &p_id) { key_id = p_id; }
godot::String NamedKeyData::get_key_id() const { return key_id; }

void NamedKeyData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String NamedKeyData::get_display_name() const { return display_name; }

void NamedKeyData::set_description(const godot::String &p_desc) { description = p_desc; }
godot::String NamedKeyData::get_description() const { return description; }

void NamedKeyData::set_reset_on_new_game_plus(bool p_reset) { reset_on_new_game_plus = p_reset; }
bool NamedKeyData::get_reset_on_new_game_plus() const { return reset_on_new_game_plus; }

// ============================================================================
// FlagNameDatabase
// ============================================================================

void FlagNameDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_entries", "entries"), &FlagNameDatabase::set_entries);
	ClassDB::bind_method(D_METHOD("get_entries"), &FlagNameDatabase::get_entries);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "entries", PROPERTY_HINT_ARRAY_TYPE, "NamedKeyData"),
			"set_entries",
			"get_entries");

	ClassDB::bind_method(D_METHOD("get_entry_by_id", "key_id"), &FlagNameDatabase::get_entry_by_id);
	ClassDB::bind_method(D_METHOD("get_display_name_by_id", "key_id"), &FlagNameDatabase::get_display_name_by_id);
	ClassDB::bind_method(D_METHOD("has_key", "key_id"), &FlagNameDatabase::has_key);
}

void FlagNameDatabase::set_entries(const godot::TypedArray<NamedKeyData> &p_entries) { entries = p_entries; }
godot::TypedArray<NamedKeyData> FlagNameDatabase::get_entries() const { return entries; }
godot::Ref<NamedKeyData> FlagNameDatabase::get_entry_by_id(const godot::String &p_key_id) const { return find_named_entry(entries, p_key_id); }
godot::String FlagNameDatabase::get_display_name_by_id(const godot::String &p_key_id) const { return resolve_named_display(entries, p_key_id); }
bool FlagNameDatabase::has_key(const godot::String &p_key_id) const { return find_named_entry(entries, p_key_id).is_valid(); }

// ============================================================================
// IntVarNameDatabase
// ============================================================================

void IntVarNameDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_entries", "entries"), &IntVarNameDatabase::set_entries);
	ClassDB::bind_method(D_METHOD("get_entries"), &IntVarNameDatabase::get_entries);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "entries", PROPERTY_HINT_ARRAY_TYPE, "NamedKeyData"),
			"set_entries",
			"get_entries");

	ClassDB::bind_method(D_METHOD("get_entry_by_id", "key_id"), &IntVarNameDatabase::get_entry_by_id);
	ClassDB::bind_method(D_METHOD("get_display_name_by_id", "key_id"), &IntVarNameDatabase::get_display_name_by_id);
	ClassDB::bind_method(D_METHOD("has_key", "key_id"), &IntVarNameDatabase::has_key);
}

void IntVarNameDatabase::set_entries(const godot::TypedArray<NamedKeyData> &p_entries) { entries = p_entries; }
godot::TypedArray<NamedKeyData> IntVarNameDatabase::get_entries() const { return entries; }
godot::Ref<NamedKeyData> IntVarNameDatabase::get_entry_by_id(const godot::String &p_key_id) const { return find_named_entry(entries, p_key_id); }
godot::String IntVarNameDatabase::get_display_name_by_id(const godot::String &p_key_id) const { return resolve_named_display(entries, p_key_id); }
bool IntVarNameDatabase::has_key(const godot::String &p_key_id) const { return find_named_entry(entries, p_key_id).is_valid(); }

// ============================================================================
// FloatVarNameDatabase
// ============================================================================

void FloatVarNameDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_entries", "entries"), &FloatVarNameDatabase::set_entries);
	ClassDB::bind_method(D_METHOD("get_entries"), &FloatVarNameDatabase::get_entries);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "entries", PROPERTY_HINT_ARRAY_TYPE, "NamedKeyData"),
			"set_entries",
			"get_entries");

	ClassDB::bind_method(D_METHOD("get_entry_by_id", "key_id"), &FloatVarNameDatabase::get_entry_by_id);
	ClassDB::bind_method(D_METHOD("get_display_name_by_id", "key_id"), &FloatVarNameDatabase::get_display_name_by_id);
	ClassDB::bind_method(D_METHOD("has_key", "key_id"), &FloatVarNameDatabase::has_key);
}

void FloatVarNameDatabase::set_entries(const godot::TypedArray<NamedKeyData> &p_entries) { entries = p_entries; }
godot::TypedArray<NamedKeyData> FloatVarNameDatabase::get_entries() const { return entries; }
godot::Ref<NamedKeyData> FloatVarNameDatabase::get_entry_by_id(const godot::String &p_key_id) const { return find_named_entry(entries, p_key_id); }
godot::String FloatVarNameDatabase::get_display_name_by_id(const godot::String &p_key_id) const { return resolve_named_display(entries, p_key_id); }
bool FloatVarNameDatabase::has_key(const godot::String &p_key_id) const { return find_named_entry(entries, p_key_id).is_valid(); }

// ============================================================================
// StringVarNameDatabase
// ============================================================================

void StringVarNameDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_entries", "entries"), &StringVarNameDatabase::set_entries);
	ClassDB::bind_method(D_METHOD("get_entries"), &StringVarNameDatabase::get_entries);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "entries", PROPERTY_HINT_ARRAY_TYPE, "NamedKeyData"),
			"set_entries",
			"get_entries");

	ClassDB::bind_method(D_METHOD("get_entry_by_id", "key_id"), &StringVarNameDatabase::get_entry_by_id);
	ClassDB::bind_method(D_METHOD("get_display_name_by_id", "key_id"), &StringVarNameDatabase::get_display_name_by_id);
	ClassDB::bind_method(D_METHOD("has_key", "key_id"), &StringVarNameDatabase::has_key);
}

void StringVarNameDatabase::set_entries(const godot::TypedArray<NamedKeyData> &p_entries) { entries = p_entries; }
godot::TypedArray<NamedKeyData> StringVarNameDatabase::get_entries() const { return entries; }
godot::Ref<NamedKeyData> StringVarNameDatabase::get_entry_by_id(const godot::String &p_key_id) const { return find_named_entry(entries, p_key_id); }
godot::String StringVarNameDatabase::get_display_name_by_id(const godot::String &p_key_id) const { return resolve_named_display(entries, p_key_id); }
bool StringVarNameDatabase::has_key(const godot::String &p_key_id) const { return find_named_entry(entries, p_key_id).is_valid(); }

} // namespace hrpg
