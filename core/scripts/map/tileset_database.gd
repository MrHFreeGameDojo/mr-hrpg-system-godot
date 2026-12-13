extends Resource
class_name TilesetDatabase

## マップ用タイルセット設定（ベース画像 0以上 + オートタイル -8〜-79 + 通行設定）を
## 複数件まとめて管理する専用データベースリソース。

@export var tilesets: Array[MapTilesetData] = []


func ensure_valid_entries() -> void:
	var cleaned: Array[MapTilesetData] = []
	for ts: MapTilesetData in tilesets:
		if ts != null:
			ts.ensure_autotile_arrays()
			cleaned.append(ts)
	tilesets = cleaned
	if tilesets.is_empty():
		tilesets.append(MapDefaultPreset.create_default_tileset())


func find_index_by_id(id: String) -> int:
	for i in range(tilesets.size()):
		if tilesets[i] != null and tilesets[i].tileset_id == id:
			return i
	return -1


func find_by_id(id: String) -> MapTilesetData:
	var idx := find_index_by_id(id)
	if idx >= 0:
		return tilesets[idx]
	return null


func get_tileset_or_default(id: String) -> MapTilesetData:
	ensure_valid_entries()
	var found := find_by_id(id)
	if found != null:
		return found
	return tilesets[0]


func generate_unique_id(prefix: String = "tileset") -> String:
	var n := maxi(1, tilesets.size() + 1)
	var candidate := "%s_%d" % [prefix, n]
	while find_index_by_id(candidate) >= 0:
		n += 1
		candidate = "%s_%d" % [prefix, n]
	return candidate


func duplicate_database() -> TilesetDatabase:
	var copy := TilesetDatabase.new()
	for ts: MapTilesetData in tilesets:
		if ts != null:
			var ts_copy := ts.duplicate(true) as MapTilesetData
			if ts_copy != null:
				ts_copy.ensure_autotile_arrays()
				copy.tilesets.append(ts_copy)
	copy.ensure_valid_entries()
	return copy
