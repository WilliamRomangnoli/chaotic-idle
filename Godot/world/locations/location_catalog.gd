extends RefCounted
const MAPS = {15: {"key": "cordac_falls", "name": "Cordac Falls", "script": "res://world/locations/cordac_rebuild/map.gd", "minimap": "res://world/locations/modular/minimap.png", "card_art": "res://ui/menus/deck_cards/cordac_falls.png", "mask": "cordac_walkable.bin", "size": [8192, 8192], "mask_size": [1600, 1600], "spawns": [[3856, 7700], [4336, 7700]]}}

static func spec(key: String) -> Dictionary:
	for item in MAPS.values():
		if item.key == key: return item
	return {}
static func has_map(key: String) -> bool:
	return not spec(key).is_empty()
static func map_script(key: String) -> Script:
	var item := spec(key)
	return load(str(item.script)) as Script if not item.is_empty() else null
static func title(key: String) -> String:
	return str(spec(key).get("name", key))
