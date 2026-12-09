extends RefCounted
# Adaptador de exploração: usa os mesmos scripts de mapa do PvP.
const LOCATIONS = preload("res://world/locations/location_catalog.gd")
const CORDAC = preload("res://world/visual/rebuild_remastered/training_map.gd")
const IMPORTED = preload("res://modes/exploration/maps/imported_map.gd")
const VILLAGE = preload("res://modes/exploration/human_world/village/village_map.gd")
const EXTRA := {"mipedim_oasis":"Oásis Mipedim", "crystal_cave":"Caverna de Cristal", "lava_pond":"Lagoa de Lava", "storm_tunnel":"Túnel da Tempestade", "fear_valley":"Vale do Medo", "glacial_plains":"Planícies Glaciais"}
const DESTINATIONS := ["chaotic_central", "human_village", "forest_of_life", "cordac_falls", "mipedim_oasis", "crystal_cave", "lava_pond", "storm_tunnel", "fear_valley", "glacial_plains"]
const LEGACY_IDS := {"pdf-p24-c05": "forest_of_life", "pdf-p23-c06": "cordac_falls"}

const HUMAN_AREAS := {"human_route": "route", "human_city": "city", "human_grove": "westernGrove", "human_lake": "lakeside", "human_home": "livingRoom", "human_bedroom": "bedroom", "human_shop": "packShop"}

static func map_script(key: String):
	if HUMAN_AREAS.has(key):
		return VILLAGE.new(HUMAN_AREAS[key])
	if key.begins_with("chaotic_"):
		return VILLAGE.new("human_world/" + key)
	if key == "human_village":
		return VILLAGE.new()
	if key == "human_school":
		return VILLAGE.new("school")
	if key == "human_laboratory":
		return VILLAGE.new("laboratory")
	var registered := LOCATIONS.registered_spec(key)
	if registered.has("constructor_key"):
		return IMPORTED.new(str(registered.constructor_key))
	return CORDAC if key == "cordac_falls" else LOCATIONS.map_script(key)

const HUMAN_NAMES := {"human_route": "Rota 01", "human_city": "Cidade de Aurora", "human_grove": "Bosque Ocidental", "human_lake": "Lagoa da Floresta", "human_home": "Casa", "human_bedroom": "Quarto", "human_shop": "Lazard Pack"}

static func title(key: String) -> String:
	if HUMAN_NAMES.has(key):
		return HUMAN_NAMES[key]
	if HUB_NAMES.has(key):
		return HUB_NAMES[key]
	if key == "human_school":
		return "Escola de Aurora"
	if key == "human_laboratory":
		return "Laboratório"
	if key == "human_village":
		return "Vila Aurora — Mundo Humano"
	return EXTRA.get(key, key) if EXTRA.has(key) else LOCATIONS.title(key)

const HUMAN_SPAWNS := {"human_route": Vector2(960, 3736), "human_city": Vector2(768, 1960), "human_grove": Vector2(1176, 512), "human_lake": Vector2(672, 512), "human_home": Vector2(384, 588), "human_bedroom": Vector2(384, 588), "human_shop": Vector2(384, 588)}

static func spawn(key: String) -> Vector2:
	if HUMAN_SPAWNS.has(key):
		return HUMAN_SPAWNS[key]
	if HUB_SPAWNS.has(key):
		return HUB_SPAWNS[key]
	if key == "human_school":
		return Vector2(104, 1312)
	if key == "human_laboratory":
		return Vector2(384, 588)
	if key == "human_village":
		return Vector2(768, 360)
	if key == "cordac_falls":
		return Vector2(2048,3955)
	var spec := LOCATIONS.spec(key)
	return Vector2(float(spec.spawns[0][0]), float(spec.spawns[0][1]))

# Interior access is contextual; school shortcut until route/city are imported.
const HUB_NAMES := {"chaotic_central": "Central de Chaotic", "chaotic_garden": "Corredor e Jardim", "chaotic_dromo": "Dromo de Batalha", "chaotic_upper": "2º andar"}
const HUB_SPAWNS := {"chaotic_central": Vector2(636, 1052), "chaotic_garden": Vector2(84, 340), "chaotic_dromo": Vector2(140, 400), "chaotic_upper": Vector2(570, 368)}
const HUMAN_LINKS := {
	"chaotic_central": [{"at": Vector2(698, 360), "radius": 60, "to": "chaotic_upper", "label": "Subir ao 2º andar", "arrival": Vector2(570, 368)}, {"at": Vector2(1322, 943), "radius": 71, "to": "chaotic_garden", "label": "Corredor e jardim", "arrival": Vector2(84, 340)}],
	"chaotic_garden": [{"at": Vector2(20, 335), "radius": 57, "to": "chaotic_central", "label": "Voltar à Central", "arrival": Vector2(1240, 940)}, {"at": Vector2(843, 335), "radius": 57, "to": "chaotic_dromo", "label": "Entrar no Dromo", "arrival": Vector2(140, 400)}],
	"chaotic_dromo": [{"at": Vector2(38, 356), "radius": 56, "to": "chaotic_garden", "label": "Voltar ao corredor", "arrival": Vector2(776, 340)}],
	"chaotic_upper": [{"at": Vector2(573, 391), "radius": 59, "to": "chaotic_central", "label": "Descer à Central", "arrival": Vector2(700, 502)}],
	"human_village": [
		{"at": Vector2(1204, 648), "radius": 52.0, "to": "human_laboratory", "label": "Entrar no laboratório", "arrival": Vector2(384, 588)},
		
	],
	"human_laboratory": [
		{"at": Vector2(384, 650), "radius": 58.0, "to": "human_village", "label": "Sair do laboratório", "arrival": Vector2(1204, 668)}
	],
	"human_school": [
		
	]
}

const NEW_LINKS := {
	"human_village": [{"at": Vector2(768, 48), "radius": 85.0, "to": "human_route", "label": "Ir para Rota 01", "arrival": Vector2(960, 3736)}, {"at": Vector2(1000, 268), "radius": 85.0, "to": "human_home", "label": "Ir para Casa", "arrival": Vector2(384, 588)}, {"at": Vector2(410, 328), "radius": 85.0, "to": "human_shop", "label": "Ir para Lazard Pack", "arrival": Vector2(384, 588)}],
	"human_route": [{"at": Vector2(960, 3736), "radius": 85.0, "to": "human_village", "label": "Voltar para Vila Aurora", "arrival": Vector2(768, 48)}, {"at": Vector2(960, 104), "radius": 85.0, "to": "human_city", "label": "Ir para Cidade de Aurora", "arrival": Vector2(768, 1960)}, {"at": Vector2(80, 2000), "radius": 85.0, "to": "human_lake", "label": "Ir para Lagoa da Floresta", "arrival": Vector2(672, 512)}],
	"human_city": [{"at": Vector2(768, 1960), "radius": 85.0, "to": "human_route", "label": "Voltar para Rota 01", "arrival": Vector2(960, 104)}, {"at": Vector2(104, 1256), "radius": 85.0, "to": "human_grove", "label": "Ir para Bosque Ocidental", "arrival": Vector2(1176, 512)}, {"at": Vector2(1432, 1256), "radius": 85.0, "to": "human_school", "label": "Ir para Escola", "arrival": Vector2(104, 1312)}],
	"human_grove": [{"at": Vector2(1176, 512), "radius": 85.0, "to": "human_city", "label": "Voltar para Cidade de Aurora", "arrival": Vector2(104, 1256)}],
	"human_school": [{"at": Vector2(104, 1312), "radius": 85.0, "to": "human_city", "label": "Voltar para Cidade de Aurora", "arrival": Vector2(1432, 1256)}],
	"human_lake": [{"at": Vector2(672, 512), "radius": 85.0, "to": "human_route", "label": "Voltar para Rota 01", "arrival": Vector2(80, 2000)}],
	"human_home": [{"at": Vector2(384, 588), "radius": 85.0, "to": "human_village", "label": "Voltar para Vila Aurora", "arrival": Vector2(1000, 268)}, {"at": Vector2(400, 276), "radius": 85.0, "to": "human_bedroom", "label": "Ir para Quarto", "arrival": Vector2(384, 588)}],
	"human_bedroom": [{"at": Vector2(384, 588), "radius": 85.0, "to": "human_home", "label": "Voltar para Casa", "arrival": Vector2(400, 276)}],
	"human_shop": [{"at": Vector2(384, 588), "radius": 85.0, "to": "human_village", "label": "Voltar para Vila Aurora", "arrival": Vector2(410, 328)}]
}

static func nearby_link(key: String, pos: Vector2) -> Dictionary:
	for link in NEW_LINKS.get(key, []):
		if pos.distance_to(link.at) <= float(link.radius):
			return link
	for link in HUMAN_LINKS.get(key, []):
		if pos.distance_to(link.at) <= float(link.radius):
			return link
	return {}
