extends RefCounted

const DATA = {"song_of_resurgence": {"card_id": 14, "name": "Song of Resurgence", "tribe": "overworld", "cost": 1, "effect": "heal", "amount": 20.0, "target": "self", "icon": "res://ui/hud/skill_icons/song_of_resurgence.png"}, "canon_of_casualty": {"card_id": 17, "name": "Canon of Casualty", "tribe": "underworld", "cost": 1, "effect": "damage", "amount": 20.0, "target": "enemy", "icon": "res://ui/hud/skill_icons/canon_of_casualty.png"}}

static func get_card(id: Variant) -> Dictionary:
	return DATA.get(str(id), {}).duplicate(true)

static func from_card_id(id: int) -> String:
	for key in DATA:
		if DATA[key].card_id == id: return key
	return ""

static func compatible(id: Variant, tribe: String) -> bool:
	var card := get_card(id)
	return not card.is_empty() and (card.tribe == "generic" or card.tribe == tribe.to_lower())
