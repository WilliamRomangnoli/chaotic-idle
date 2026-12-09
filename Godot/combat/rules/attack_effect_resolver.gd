extends RefCounted
const TCG = preload("res://combat/rules/damage_calculator.gd")
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
## Runtime metadata for existing cards; geometry remains in category executors.
const DB = preload("res://combat/rules/attack_database.gd")
static func rule(card: int) -> Dictionary:
	return DB.CARDS.get(card, {}).get("effects", {})
static func cast(actor: Dictionary, card: int, target: Dictionary = {}, hive_consent: bool = false) -> bool:
	var effect := rule(card)
	if not effect.get("utility_only", false): return false
	if effect.get("hive_call", false):
		preload("res://combat/rules/hive_manager.gd").call_hive(actor, hive_consent)
		return true
	var eligible: bool = false
	if effect.has("challenge"):
		var challenge: Array = effect.challenge
		eligible = not target.is_empty() and TCG.discipline(actor, challenge[0]) - TCG.discipline(target, challenge[0]) >= float(challenge[1])
	else:
		var check: Array = effect.check
		eligible = TCG.discipline(actor, check[0]) >= float(check[1])
	if eligible:
		preload("res://combat/status_effects/effect_executor.gd").execute(actor, {"effect":"heal", "amount":effect.heal})
	return true
static func on_hit(actor: Dictionary, target: Dictionary, card: int) -> Array:
	var effect := rule(card)
	var labels: Array = []
	if effect.has("stat") and effect.element in actor.get("elements", []):
		var key: String = effect.stat
		var before := TCG.discipline(target,key)
		preload("res://combat/status_effects/effect_executor.gd").execute(target, {"effect":"discipline", "stat":key, "amount":effect.delta})
		var lost := int(before - TCG.discipline(target,key))
		if lost > 0: labels.append(key.to_upper()+" -"+str(lost))
	labels.append_array(preload("res://combat/rules/special_attack_effects.gd").resolve(actor,target,effect.get("special",[])))
	if card == 44 and float(target.get("energy", 0.0)) > 0.0 and STATUS.apply(target, "root", 2.0):
		target["dash_left"] = 0.0
		labels.append("ROOT")
	if effect.has("slow") and float(target.get("energy", 0.0)) > 0.0:
		var slow: Dictionary = effect.slow
		if STATUS.apply(target, "slow", float(slow.duration), float(slow.amount)):
			labels.append("SLOW")
	return labels
static func hit_amount(card: int, base: float, bonus: float, already_hit: bool) -> float:
	if rule(card).get("periodic",false): return base*PARAMS.TORRENT_DAMAGE_FRACTION + (0.0 if already_hit else bonus)
	return base+bonus
