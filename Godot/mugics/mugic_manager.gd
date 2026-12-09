extends RefCounted

const DB = preload("res://mugics/mugic_database.gd")
const STATS = preload("res://creatures/shared/creature_stats.gd")
const TCG = preload("res://combat/rules/damage_calculator.gd")
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
const SLOTS := ["song_of_resurgence", "", ""] # Legacy solo default.

static func initial_count(creature: String) -> int:
	return int(STATS.DATA.get(creature.to_lower(), {}).get("mugic", 0))

static func cost(id: Variant) -> int:
	return int(DB.get_card(id).get("cost", 0))

static func location_cost(actor: Dictionary, card: Dictionary) -> int:
	var location: Dictionary = TCG.RULES.locations.get(actor.get("location", ""), {})
	return int(card.get("cost", 0)) + (int(location.get("mugic_extra", 0)) if card.get("tribe", "") == location.get("mugic_tribe", "-") else 0)

static func can_cast(actor: Dictionary, slot: int) -> bool:
	var slots: Array = actor.get("mugic_slots", [])
	var spent: Array = actor.get("mugic_spent", [])
	if slot < 0 or slot >= slots.size() or slot >= spent.size() or spent[slot]: return false
	var card := DB.get_card(slots[slot])
	if STATUS.active(actor,"generic_mugic_only") and card.get("tribe") != "generic": return false
	return not card.is_empty() and DB.compatible(slots[slot], TCG.profile(actor.creature).tribe) and actor.mugic >= location_cost(actor, card) and actor.energy > 0 and STATUS.can_act(actor)

static func cast(actor: Dictionary, enemy: Dictionary, slot: int) -> bool:
	if not can_cast(actor, slot): return false
	var card := DB.get_card(actor.mugic_slots[slot])
	if card.target not in ["self", "enemy"]: return false
	var target: Dictionary = actor if card.target == "self" else enemy
	if target.is_empty() or target.energy <= 0: return false
	if not preload("res://combat/status_effects/effect_executor.gd").execute(target, card): return false
	actor.mugic -= location_cost(actor, card)
	actor.mugic_spent[slot] = true
	return true
