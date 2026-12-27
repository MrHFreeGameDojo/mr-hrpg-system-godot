#ifndef HRPG_BATTLER_DATABASE_H
#define HRPG_BATTLER_DATABASE_H

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battler_data.h"

namespace hrpg {

// 複数の BattlerData を単一の .tres ファイルで一元管理するためのデータベース Resource。
// Godot エディタ上で全味方・全敵データを一覧・編集でき、battler_id による検索 API を提供する。
class BattlerDatabase : public godot::Resource {
	GDCLASS(BattlerDatabase, godot::Resource)

private:
	godot::TypedArray<BattlerData> battlers;

protected:
	static void _bind_methods();

public:
	BattlerDatabase() = default;
	~BattlerDatabase() override = default;

	void set_battlers(const godot::TypedArray<BattlerData> &p_battlers);
	godot::TypedArray<BattlerData> get_battlers() const;

	// battler_id から対応する BattlerData を検索
	godot::Ref<BattlerData> get_battler_by_id(const godot::String &p_battler_id) const;

	// battler_id 配列から BattlerData 配列を一括解決
	godot::TypedArray<BattlerData> get_battlers_by_ids(const godot::PackedStringArray &p_battler_ids) const;

	// レベル参照チェーンを循環参照ガード付きで解決し、共有元の味方バトラーIDを返す（未設定・無効・循環時は自身ID）
	godot::String resolve_level_reference_id(const godot::String &p_battler_id) const;
};

} // namespace hrpg

#endif // HRPG_BATTLER_DATABASE_H
