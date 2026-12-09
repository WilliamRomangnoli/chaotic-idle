extends RefCounted
const ATTACKS = preload("res://combat/rules/attack_database.gd")
const TCG = preload("res://combat/rules/damage_calculator.gd")
const EFFECTS = preload("res://combat/rules/attack_effect_resolver.gd")
const GEAR = preload("res://battlegears/battlegear_manager.gd")
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
static func card_rule(card: int) -> Dictionary:
	return {"base":TCG.RULES["basic"]} if card == -1 else ATTACKS.damage_rule(card)
static func damage(actor: Dictionary, target: Dictionary, card: int) -> float:
	return TCG.card_damage(actor,card_rule(card),target)
static func hit(actor: Dictionary, target: Dictionary, card: int, bonus: float, already_hit: bool) -> float:
	var amount := EFFECTS.hit_amount(card,damage(actor,target,card),bonus,already_hit)
	var location: Dictionary = TCG.RULES.locations.get(actor.get("location", ""), {})
	if card >= 0 and not actor.get("location_first_hit_used", false):
		actor["location_first_hit_used"] = true
		if TCG.profile(actor.creature).tribe == location.get("first_hit_tribe", ""):
			amount += float(location.get("first_hit_bonus", 0))
		var stat := str(location.get("first_hit_zero_stat", ""))
		if not stat.is_empty() and TCG.discipline(actor, stat) < TCG.discipline(target, stat): amount = 0.0
	if amount > 0.0:
		amount += GEAR.contact_damage_bonus(target)
	STATUS.damage(target,amount)
	return amount
