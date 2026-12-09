extends RefCounted
const MAPS = {15: {"key": "cordac_falls", "name": "Cordac Falls", "script": "res://world/locations/cordac_rebuild/map.gd", "minimap": "res://world/locations/modular/minimap.png", "card_art": "res://ui/menus/deck_cards/cordac_falls.png", "mask": "cordac_walkable.bin", "size": [8192, 8192], "mask_size": [1600, 1600], "spawns": [[3856, 7700], [4336, 7700]]}, 82: {"key": "forest_of_life", "name": "Floresta da Vida", "script": "res://world/locations/forest_of_life/map.gd", "minimap": "res://world/locations/forest_of_life/minimapa.png", "card_art": "res://ui/menus/deck_cards/forest_of_life.png", "mask": "forest_walkable.bin", "size": [6016, 3328], "mask_size": [1504, 832], "spawns": [[2750, 2800], [3250, 2800]]}, 83: {"key": "lava_pond", "name": "Lava Pond", "initiative": "speed", "card_art": "res://ui/menus/deck_cards/lava_pond.png", "script": "res://modes/exploration/maps/imported_map.gd", "constructor_key": "lava_pond", "size": [2592, 2592], "spawns": [[1160, 2396], [1400, 2396]], "minimap": "res://modes/exploration/maps/data/perim_exportado/lagoa_de_lava/minimapa.png"}, 84: {"key": "mipedim_oasis", "name": "Mipedim Oasis", "initiative": "courage", "card_art": "res://ui/menus/deck_cards/mipedim_oasis.png", "script": "res://modes/exploration/maps/imported_map.gd", "constructor_key": "mipedim_oasis", "size": [16384, 9216], "spawns": [[3150, 3260], [3390, 3260]]}, 85: {"key": "fear_valley", "name": "Fear Valley", "initiative": "wisdom", "card_art": "res://ui/menus/deck_cards/fear_valley.png", "script": "res://modes/exploration/maps/imported_map.gd", "constructor_key": "fear_valley", "size": [13312, 7424], "spawns": [[6152, 3968], [6392, 3968]], "minimap": "res://modes/exploration/maps/data/perim_exportado/vale_do_medo/minimapa.png"}, 86: {"key": "glacial_plains", "name": "Glacier Plains", "initiative": "power", "card_art": "res://ui/menus/deck_cards/glacial_plains.png", "script": "res://modes/exploration/maps/imported_map.gd", "constructor_key": "glacial_plains", "size": [4992, 3328], "spawns": [[2392, 2608], [2632, 2608]], "minimap": "res://modes/exploration/maps/data/mapas_tiled/planicies_glaciais/minimapa.png"}, 87: {"key": "crystal_cave", "name": "Crystal Cave", "initiative": "speed", "card_art": "res://ui/menus/deck_cards/crystal_cave.png", "script": "res://modes/exploration/maps/imported_map.gd", "constructor_key": "crystal_cave", "size": [2290, 2290], "spawns": [[904, 1768], [1144, 1768]], "minimap": "res://modes/exploration/maps/data/perim_exportado/caverna_de_cristal/minimapa.png"}, 88: {"key": "storm_tunnel", "name": "Storm Tunnel", "initiative": "power", "card_art": "res://ui/menus/deck_cards/storm_tunnel.png", "script": "res://modes/exploration/maps/imported_map.gd", "constructor_key": "storm_tunnel", "size": [2172.5, 2172.5], "spawns": [[966.25, 1830], [1206.25, 1830]], "minimap": "res://modes/exploration/maps/data/perim_exportado/tunel_da_tempestade/minimapa.png"}}

const PENDING_MAPS = {}

static func card_spec(card_id: int) -> Dictionary:
	return MAPS.get(card_id, PENDING_MAPS.get(card_id, {}))

static func registered_spec(key: String) -> Dictionary:
	for item in PENDING_MAPS.values():
		if item.key == key: return item
	return spec(key)

static func spec(key: String) -> Dictionary:
	for item in MAPS.values():
		if item.key == key: return item
	return {}
static func has_map(key: String) -> bool:
	return not spec(key).is_empty()
static func map_script(key: String):
	var item := spec(key)
	if item.has("constructor_key"):
		return load(str(item.script)).new(str(item.constructor_key), true)
	return load(str(item.script)) as Script if not item.is_empty() else null
static func title(key: String) -> String:
	return str(spec(key).get("name", key))
