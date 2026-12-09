extends RefCounted

# Atividades provisórias; recompensas e duração serão balanceadas depois.
const ACTIVITIES = {
	"forest_explore": {"name": "Explorar a Floresta da Vida", "map": "forest_of_life", "seconds": 60.0, "items": {"fragmento_idle_teste": 1}},
	"cordac_explore": {"name": "Explorar Cordac Falls", "map": "cordac_falls", "seconds": 60.0, "items": {"fragmento_idle_teste": 1}}
}

static func available(map_id: String) -> Array:
	var result: Array = []
	for id in ACTIVITIES:
		if ACTIVITIES[id].map == map_id:
			result.append(id)
	return result
