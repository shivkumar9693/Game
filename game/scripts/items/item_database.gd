extends RefCounted
## Loads and caches weapon/item definitions from res://data/items.json.

const ITEMS_PATH := "res://data/items.json"

static var _cache: Dictionary = {}


static func get_all() -> Dictionary:
	if _cache.is_empty():
		_load()
	return _cache


static func get_item(item_id: String) -> Dictionary:
	var all_items: Dictionary = get_all()
	if all_items.has(item_id):
		return all_items[item_id]
	return {}


static func get_spawnable_ids() -> Array[String]:
	return [
		"cricket_bat",
		"gulel",
		"cooker_grenade",
		"chilli_bomb",
		"chai_cup",
		"stones",
		"chappal",
	]


static func get_color(item_id: String) -> Color:
	var item: Dictionary = get_item(item_id)
	if item.has("color"):
		return Color(String(item["color"]))
	return Color.WHITE


static func _load() -> void:
	if not FileAccess.file_exists(ITEMS_PATH):
		push_error("Missing items data file: %s" % ITEMS_PATH)
		return
	var f := FileAccess.open(ITEMS_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_cache = parsed
