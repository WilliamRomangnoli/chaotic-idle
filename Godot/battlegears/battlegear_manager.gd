extends RefCounted
const DATABASE = preload("res://battlegears/battlegear_database.gd")

static func active_rules(actor: Dictionary) -> Dictionary:
	return DATABASE.DATA.get(actor.get("battlegear", ""), {}) if actor.get("gear_state", "active") == "active" else {}

static func allows_movement(actor: Dictionary) -> bool:
	return not bool(active_rules(actor).get("immobile", false))

static func allows_ability(actor: Dictionary) -> bool:
	return not bool(active_rules(actor).get("no_abilities", false))

static func contact_damage_bonus(actor: Dictionary) -> float:
	return float(active_rules(actor).get("incoming", 0.0))

static func elemental_bonus(actor: Dictionary, element: String, tribe: String) -> int:
	var rules := active_rules(actor)
	return int(rules.get(element, 0)) if rules.get(element + "_tribe", tribe) == tribe else 0

static func opening_choice_count(actor: Dictionary) -> int:
	return int(active_rules(actor).get("opening_choice_count", 0))

static func opening_options(pile: Array, count: int) -> Array:
	var options: Array = []
	for i in range(mini(count, pile.size())):
		options.append(pile[pile.size() - 1 - i])
	return options

static func choose_opening_card(pile: Array, count: int, index: int) -> bool:
	if count <= 0 or pile.size() < count or index < 0 or index >= count:
		return false
	var options: Array = []
	for i in range(count):
		options.append(pile.pop_back())
	var chosen: Variant = options.pop_at(index)
	for card in options:
		pile.push_front(card)
	pile.append(chosen)
	return true
