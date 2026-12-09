extends RefCounted
## Same card schema as Servidor/tcg_rules.json. No damage is applied by PvP visuals.
const CREATURES = preload("res://creatures/shared/creature_database.gd")
const RULES = {"creatures": CREATURES.PROFILES, "gears": {"viledriver": {"fire": 5}, "aqua_shield": {"energy": 5, "heal": 15}, "cyclance": {"grant": "air"}, "diamond_of_vlaric": {"grant": "earth"}, "dragon_pulse": {"courage": 25}, "elixir_of_tenacity": {"courage": 10, "speed": 10, "energy": 10, "power_min": 50}, "whepcrack": {"power": 15, "fire": 5, "fire_tribe": "underworld"}, "gauntlets_of_might": {"power": 25}, "liquilizer": {"grant": "water"}, "mipedian_cactus": {"wisdom": 15, "board_move_mugic": 1}, "mowercycle": {"speed": 25}, "mugicians_lyre": {"mugic": 1}, "vlaric_shard": {"earth": 5}, "torwegg": {"air": 5}, "nexus_fuse": {"energy": 5, "damage": 15}, "phobia_mask": {"intimidate": {"courage": 10, "power": 10}}, "riverland_star": {"courage": 15, "water_heal": 5}, "prism_of_vacuity": {"energy": 5, "reduce_power": 20}, "pyroblaster": {"grant": "fire"}, "ring_of_naarin": {"power": 10, "wisdom": 10, "energy": 10, "courage_min": 50}, "staff_of_wisdom": {"wisdom": 25}, "stone_mail": {"energy": 50, "immobile": true, "no_abilities": true, "incoming": 5}, "talisman_of_the_mandiblor": {"speed": 15}, "torrent_krinth": {"water": 5}, "orb_of_foresight": {"opening_choice_count": 3}}, "attacks": {"MAXXOR": [{"name": "Rock Wave", "base": 5, "elements": {"earth": 5}, "check": ["wisdom", 75, 10], "parts": 5}, {"name": "Shadow Strike", "base": 0, "challenge": ["courage", 15, 10]}, {"name": "Lavalanche", "base": 10, "elements": {"fire": 5, "earth": 5}}], "FRAFDO": [{"name": "Ektoplasm", "base": 0, "check": ["power", 50, 5]}, {"name": "Skeletal Strike", "base": 10, "challenge": ["courage", 15, 10]}, {"name": "Power Pulse", "base": 10, "challenge": ["power", 15, 10], "parts": 7}]}, "basic": 10, "locations": {"cordac_falls": {"initiative_tribe": "overworld", "energy_bonus": 5, "required_tribe": "overworld"}, "forest_of_life": {"initiative_tribe": "", "energy_bonus": 0, "required_tribe": "", "initiative_stat": "wisdom", "opening_energy_stat": "power", "opening_energy_bonus": 5}, "lava_pond": {"initiative_tribe": "", "energy_bonus": 0, "required_tribe": "", "initiative_stat": "speed", "element_damage": {"fire": 5, "air": -5}, "grant_creature": "MAGMON", "grant_element": "fire"}, "mipedim_oasis": {"initiative_tribe": "", "energy_bonus": 0, "required_tribe": "", "initiative_stat": "courage", "first_hit_tribe": "mipedian", "first_hit_bonus": 10}, "fear_valley": {"initiative_tribe": "", "energy_bonus": 0, "required_tribe": "", "initiative_stat": "wisdom", "opening_loss_stat": "courage", "opening_loss": 10}, "glacial_plains": {"initiative_tribe": "", "energy_bonus": 0, "required_tribe": "", "initiative_stat": "power", "mugic_tribe": "underworld", "mugic_extra": 1}, "crystal_cave": {"initiative_tribe": "", "energy_bonus": 0, "required_tribe": "", "initiative_stat": "speed", "first_hit_zero_stat": "speed"}, "storm_tunnel": {"initiative_tribe": "", "energy_bonus": 0, "required_tribe": "", "initiative_stat": "power", "element_damage": {"air": 5, "water": -5}}}}

static func profile(creature: String) -> Dictionary:
	var p: Dictionary = RULES["creatures"][creature.to_upper()].duplicate(true)
	p["creature"] = creature.to_upper()
	return p

static func discipline(p: Dictionary, stat: String) -> float:
	var base: Dictionary = RULES["creatures"][p["creature"]]
	var value: float = float(p.get("disciplines", {}).get(stat, base[stat]))
	value += float(p.get("discipline_modifiers", {}).get(stat, 0))
	if p.get("gear_state", "active") == "active":
		value += float(RULES.gears.get(p.get("battlegear", ""), {}).get(stat, 0))
	value -= float(p.get("gear_intimidate", {}).get(stat, 0))
	if stat == "courage" and profile(p["creature"]).get("ability") == "support":
		value += 5.0 * maxf(0.0, float(p.get("adjacent_overworld_allies", 0)))
	return maxf(0.0, value)

static func attack_damage(p: Dictionary, k: int, target: Dictionary) -> float:
	if k == 3:
		return float(RULES["basic"])
	var ids: Array = p.get("attack_ids", [])
	if k >= 0 and k < ids.size():
		return card_damage(p, preload("res://combat/rules/attack_database.gd").damage_rule(int(ids[k])), target)
	var card: Dictionary = RULES["attacks"].get(p["creature"], [])[k]
	return card_damage(p, card, target)

static func card_damage(p: Dictionary, card: Dictionary, target: Dictionary) -> float:
	var total: float = float(card["base"])
	var elements: Array = p.get("elements", RULES["creatures"][p["creature"]]["elements"])
	var gear: Dictionary = RULES["gears"].get(p.get("battlegear", ""), {}) if p.get("gear_state", "active") == "active" else {}
	for element in card.get("elements", {}):
		if element in elements:
			total += float(card["elements"][element])
			if gear.get(str(element)+"_tribe", RULES.creatures[p.creature].tribe) == RULES.creatures[p.creature].tribe:
				total += float(gear.get(element, 0))
	if card.has("check"):
		var check: Array = card["check"]
		if discipline(p, str(check[0])) >= float(check[1]):
			total += float(check[2])
	if card.has("challenge"):
		var challenge: Array = card["challenge"]
		var stat: String = str(challenge[0])
		if discipline(p, stat) - discipline(target, stat) >= float(challenge[1]):
			total += float(challenge[2])
	for entry in card.get("discipline_bonus", []):
		var step: float = float(entry[1])
		if step > 0.0:
			total += floor(discipline(p, str(entry[0])) / step) * float(entry[2])
	for check_entry in card.get("checks", []):
		if discipline(p, str(check_entry[0])) >= float(check_entry[1]):
			total += float(check_entry[2])
	if card.has("all_lower"):
		var lower: bool = float(p.energy) < float(target.energy)
		for stat in ["power", "courage", "wisdom", "speed"]:
			lower = lower and discipline(p, stat) < discipline(target, stat)
		if lower: total += float(card.all_lower)
	var location: Dictionary = RULES.locations.get(p.get("location", ""), {})
	for element in location.get("element_damage", {}):
		if element in elements and card.get("elements", {}).get(element, 0) > 0:
			total += float(location.element_damage[element])
	return maxf(0.0, total)
