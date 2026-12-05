extends RefCounted
const CREATURES = preload("res://creatures/shared/creature_database.gd")
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
const GEAR = preload("res://battlegears/battlegear_manager.gd")
static func kind(actor: Dictionary) -> String:
	return str(CREATURES.profile(actor.creature).get("ability", ""))
static func activate(actor: Dictionary, counter_open: bool) -> Dictionary:
	if not STATUS.can_act(actor) or not GEAR.allows_ability(actor): return {"ok":false,"counter":false}
	match kind(actor):
		"heal":
			if actor.mugic < 1: return {"ok":false,"counter":false}
			actor.mugic -= 1
			preload("res://combat/status_effects/effect_executor.gd").execute(actor, {"effect":"heal", "amount":10.0})
			return {"ok":true,"counter":false}
		"counter":
			if counter_open and actor.mugic >= 3:
				actor.mugic -= 3
				return {"ok":true,"counter":true}
	return {"ok":false,"counter":false}
static func attack_bonus(actor: Dictionary, eligible: bool) -> int:
	if eligible and actor.get("strike_ready", false):
		actor.strike_ready = false
		return 20
	return 0
