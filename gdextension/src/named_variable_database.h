#ifndef HRPG_NAMED_VARIABLE_DATABASE_H
#define HRPG_NAMED_VARIABLE_DATABASE_H

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// フラグ名・各種変数名の1エントリ定義
class NamedKeyData : public godot::Resource {
	GDCLASS(NamedKeyData, godot::Resource)

private:
	godot::String key_id = "1";
	godot::String display_name = godot::String::utf8("新規項目");
	godot::String description;
	bool reset_on_new_game_plus = true; // フラグ名／通常／小数点／文字列変数名：デフォルトON

protected:
	static void _bind_methods();

public:
	NamedKeyData() = default;
	~NamedKeyData() override = default;

	void set_key_id(const godot::String &p_id);
	godot::String get_key_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_description(const godot::String &p_desc);
	godot::String get_description() const;

	void set_reset_on_new_game_plus(bool p_reset);
	bool get_reset_on_new_game_plus() const;
};

// フラグ名データベース (flag_name_database.tres)
class FlagNameDatabase : public godot::Resource {
	GDCLASS(FlagNameDatabase, godot::Resource)

private:
	godot::TypedArray<NamedKeyData> entries;

protected:
	static void _bind_methods();

public:
	FlagNameDatabase() = default;
	~FlagNameDatabase() override = default;

	void set_entries(const godot::TypedArray<NamedKeyData> &p_entries);
	godot::TypedArray<NamedKeyData> get_entries() const;

	godot::Ref<NamedKeyData> get_entry_by_id(const godot::String &p_key_id) const;
	godot::String get_display_name_by_id(const godot::String &p_key_id) const;
	bool has_key(const godot::String &p_key_id) const;
};

// 通常変数名データベース (int_var_name_database.tres)
class IntVarNameDatabase : public godot::Resource {
	GDCLASS(IntVarNameDatabase, godot::Resource)

private:
	godot::TypedArray<NamedKeyData> entries;

protected:
	static void _bind_methods();

public:
	IntVarNameDatabase() = default;
	~IntVarNameDatabase() override = default;

	void set_entries(const godot::TypedArray<NamedKeyData> &p_entries);
	godot::TypedArray<NamedKeyData> get_entries() const;

	godot::Ref<NamedKeyData> get_entry_by_id(const godot::String &p_key_id) const;
	godot::String get_display_name_by_id(const godot::String &p_key_id) const;
	bool has_key(const godot::String &p_key_id) const;
};

// 小数点変数名データベース (float_var_name_database.tres)
class FloatVarNameDatabase : public godot::Resource {
	GDCLASS(FloatVarNameDatabase, godot::Resource)

private:
	godot::TypedArray<NamedKeyData> entries;

protected:
	static void _bind_methods();

public:
	FloatVarNameDatabase() = default;
	~FloatVarNameDatabase() override = default;

	void set_entries(const godot::TypedArray<NamedKeyData> &p_entries);
	godot::TypedArray<NamedKeyData> get_entries() const;

	godot::Ref<NamedKeyData> get_entry_by_id(const godot::String &p_key_id) const;
	godot::String get_display_name_by_id(const godot::String &p_key_id) const;
	bool has_key(const godot::String &p_key_id) const;
};

// 文字列変数名データベース (string_var_name_database.tres)
class StringVarNameDatabase : public godot::Resource {
	GDCLASS(StringVarNameDatabase, godot::Resource)

private:
	godot::TypedArray<NamedKeyData> entries;

protected:
	static void _bind_methods();

public:
	StringVarNameDatabase() = default;
	~StringVarNameDatabase() override = default;

	void set_entries(const godot::TypedArray<NamedKeyData> &p_entries);
	godot::TypedArray<NamedKeyData> get_entries() const;

	godot::Ref<NamedKeyData> get_entry_by_id(const godot::String &p_key_id) const;
	godot::String get_display_name_by_id(const godot::String &p_key_id) const;
	bool has_key(const godot::String &p_key_id) const;
};

} // namespace hrpg

#endif // HRPG_NAMED_VARIABLE_DATABASE_H
