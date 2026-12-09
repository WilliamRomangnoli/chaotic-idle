extends RefCounted
# Adaptador de exploração: usa os mesmos scripts de mapa do PvP.
const LOCATIONS = preload("res://world/locations/location_catalog.gd")
const CORDAC = preload("res://world/visual/rebuild_remastered/training_map.gd")
const IMPORTED = preload("res://modes/exploration/maps/imported_map.gd")
const VILLAGE = preload("res://modes/exploration/human_world/village/village_map.gd")
const EXTRA := {"mipedim_oasis":"Oásis Mipedim", "crystal_cave":"Caverna de Cristal", "lava_pond":"Lagoa de Lava", "storm_tunnel":"Túnel da Tempestade", "fear_valley":"Vale do Medo", "glacial_plains":"Planícies Glaciais"}
const DESTINATIONS := ["human_village", "chaotic_central", "forest_of_life", "cordac_falls", "mipedim_oasis", "crystal_cave", "lava_pond", "storm_tunnel", "fear_valley", "glacial_plains"]
const LEGACY_IDS := {"pdf-p24-c05": "forest_of_life", "pdf-p23-c06": "cordac_falls"}

static func map_script(key: String):
	if key.begins_with("chaotic_"):
		return VILLAGE.new(key)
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

static func title(key: String) -> String:
	if key == "chaotic_central":
		return "Central de Chaotic"
	if key == "chaotic_garden":
		return "Corredor e Jardim"
	if key == "chaotic_dromo":
		return "Dromo de Batalha"
	if key == "chaotic_upper":
		return "2º andar"
	if key == "human_school":
		return "Escola de Aurora"
	if key == "human_laboratory":
		return "Laboratório"
	if key == "human_village":
		return "Vila Aurora — Mundo Humano"
	return EXTRA.get(key, key) if EXTRA.has(key) else LOCATIONS.title(key)

static func spawn(key: String) -> Vector2:
	if key == "chaotic_central":
		return Vector2(636, 1052)
	if key == "chaotic_garden":
		return Vector2(84, 340)
	if key == "chaotic_dromo":
		return Vector2(140, 400)
	if key == "chaotic_upper":
		return Vector2(570, 368)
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
const HUMAN_LINKS := {
	"chaotic_central": [
		{"at": Vector2(698, 360), "radius": 48.0, "to": "chaotic_upper", "label": "Subir ao 2º andar", "arrival": Vector2(570, 368)},
		{"at": Vector2(1322, 942), "radius": 48.0, "to": "chaotic_garden", "label": "Corredor e jardim", "arrival": Vector2(84, 340)}
	],
	"chaotic_garden": [
		{"at": Vector2(20, 334), "radius": 48.0, "to": "chaotic_central", "label": "Voltar à Central", "arrival": Vector2(1240, 940)},
		{"at": Vector2(842, 334), "radius": 48.0, "to": "chaotic_dromo", "label": "Entrar no Dromo", "arrival": Vector2(140, 400)}
	],
	"chaotic_dromo": [
		{"at": Vector2(38, 356), "radius": 48.0, "to": "chaotic_garden", "label": "Voltar ao corredor", "arrival": Vector2(776, 340)}
	],
	"chaotic_upper": [
		{"at": Vector2(572, 390), "radius": 48.0, "to": "chaotic_central", "label": "Descer à Central", "arrival": Vector2(700, 502)}
	],
	"human_village": [
		{"at": Vector2(1204, 648), "radius": 52.0, "to": "human_laboratory", "label": "Entrar no laboratório", "arrival": Vector2(384, 588)},
		{"at": Vector2(768, 48), "radius": 72.0, "to": "human_school", "label": "Ir à escola", "arrival": Vector2(104, 1312)}
	],
	"human_laboratory": [
		{"at": Vector2(384, 650), "radius": 58.0, "to": "human_village", "label": "Sair do laboratório", "arrival": Vector2(1204, 668)}
	],
	"human_school": [
		{"at": Vector2(104, 1312), "radius": 80.0, "to": "human_village", "label": "Voltar à vila", "arrival": Vector2(768, 72)}
	]
}

static func nearby_link(key: String, pos: Vector2) -> Dictionary:
	for link in HUMAN_LINKS.get(key, []):
		if pos.distance_to(link.at) <= float(link.radius):
			return link
	return {}
