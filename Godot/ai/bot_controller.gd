extends RefCounted
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const RESOLVER = preload("res://combat/rules/combat_rule_resolver.gd")
const INTERACTIONS = preload("res://combat/interactions/combat_interaction_rules.gd")
const HIVE = preload("res://combat/rules/hive_manager.gd")
const ATTACKS = [0, 8, 55, 10, 44, 44, 1, 56, 62, 78]
static func deck() -> Dictionary:
	return {"name":"Odu-Bathax Test","format":1,"attacks":ATTACKS.duplicate(),"categories":{"creature":[19],"battlegear":[41],"mugic":[-1]},"locations":[15]}
static func reach(card: int) -> float:
	match PARAMS.kind(card):
		"basic", "melee", "lunge": return 90.0
		"heal": return 10000.0
		"homing": return 380.0
		"wave": return 280.0
		"cone", "fan": return 220.0
		"radial": return PARAMS.area_radius(card)
		"barrier", "area", "periodic": return 230.0
	return 300.0
static func choose(actor: Dictionary, target: Dictionary, hand: Array, cooldowns: Array, clock: float, distance: float, difficulty: int = 1) -> int:
	var best := -1
	var score := 0.0
	for k in 4:
		if clock < float(cooldowns[k]): continue
		var card := int(hand[k]) if k < 3 else -1
		if distance > reach(card) or not INTERACTIONS.can_attack(actor,target,card): continue
		var value := RESOLVER.damage(actor,target,card)
		if card == 10: value = 12.0 if actor.energy <= actor.max_energy-5 else 0.0
		if card == 78: value = 18.0 if actor.mugic > 0 and not HIVE.active(actor) else 0.0
		if card == 44: value += 3.0
		if value <= 0.0: continue
		if difficulty == 0: value *= randf_range(0.35, 1.65)
		elif difficulty == 1: value *= randf_range(0.8, 1.2)
		if value > score:
			best = k
			score = value
	return best
