extends RefCounted
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
const CREATURES = preload("res://creatures/shared/creature_database.gd")
static func eligible(actor: Dictionary) -> bool:
	return CREATURES.PROFILES.get(str(actor.get("creature", "")), {}).get("tribe", "") == "danian"
const DURATION = 15.0
static func active(actor: Dictionary) -> bool:
	return eligible(actor) and STATUS.active(actor, "hive_active")
static func activate(actor: Dictionary, duration: float = DURATION) -> bool:
	return eligible(actor) and float(actor.get("energy",0)) > 0 and STATUS.apply(actor,"hive_active",duration)
static func call_hive(actor: Dictionary, consent: bool) -> bool:
	if not consent or int(actor.get("mugic",0)) < 1 or not STATUS.can_act(actor): return false
	if not activate(actor): return false
	actor["mugic"] -= 1
	return true
