extends RefCounted
## Official PvP IDs only. No duplicate card catalog.
const VALIDATOR = preload("res://core/deck_validator.gd")
const STORE = preload("res://core/collection/profile_store.gd")

static func category(card_id: int) -> String:
	return VALIDATOR.category(card_id)

static func is_official(card_id: int) -> bool:
	return not category(card_id).is_empty()

static func load_collection(profile: String) -> Dictionary:
	var data := STORE.load_profile(profile)
	if data.error != OK:
		return {"error": data.error, "cards": {}}
	var cards := {}
	for id in data.cards:
		var text_id := str(id)
		if not text_id.is_valid_int():
			continue
		var numeric_id := int(text_id)
		if is_official(numeric_id):
			cards[numeric_id] = int(cards.get(numeric_id, 0)) + int(data.cards[id])
	return {"error": OK, "cards": cards}

static func quantity(profile: String, card_id: int) -> int:
	var result := load_collection(profile)
	return int(result.cards.get(card_id, 0)) if result.error == OK else -1

static func owns(profile: String, card_id: int, amount: int = 1) -> bool:
	return amount > 0 and quantity(profile, card_id) >= amount

static func grant_cards(profile: String, cards: Dictionary, receipt: String) -> int:
	return grant_reward(profile, cards, {}, receipt)

static func grant_reward(profile: String, cards: Dictionary, items: Dictionary, receipt: String) -> int:
	for id in cards:
		if not id is int or not is_official(id):
			return ERR_INVALID_PARAMETER
	for id in items:
		if not id is String or id.strip_edges().is_empty():
			return ERR_INVALID_PARAMETER
	return STORE.grant(profile, cards, items, receipt)
