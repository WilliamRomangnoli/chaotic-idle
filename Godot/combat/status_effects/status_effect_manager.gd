extends RefCounted
## Battle-local effects. Discipline changes never expire on a timer.
const DISCIPLINES = ["courage", "power", "wisdom", "speed"]
const TIMED = ["slow", "root", "stun", "silence", "shield", "immunity", "invulnerability", "damage_over_time", "heal_over_time", "invisibility", "damage_reduction", "generic_mugic_only", "hive_active"]

static func reset(actor: Dictionary) -> void:
	actor["discipline_modifiers"] = {}
	actor["status_effects"] = []

static func modify_discipline(actor: Dictionary, stat: String, amount: float) -> bool:
	if stat not in DISCIPLINES or not is_finite(amount): return false
	var mods: Dictionary = actor.get("discipline_modifiers", {})
	mods[stat] = float(mods.get(stat, 0)) + amount
	actor["discipline_modifiers"] = mods
	return true

static func active(actor: Dictionary, kind: String) -> bool:
	for effect in actor.get("status_effects", []):
		if effect.kind == kind: return true
	return false

static func apply(actor: Dictionary, kind: String, duration: float, amount: float = 0.0, interval: float = 1.0, blocked: Array = []) -> bool:
	if kind not in TIMED or duration <= 0.0 or not is_finite(duration) or not is_finite(amount) or amount < 0.0 or not is_finite(interval) or interval <= 0.0: return false
	for effect in actor.get("status_effects", []):
		if effect.kind == "immunity" and kind in effect.blocked: return false
	var effects: Array = actor.get("status_effects", [])
	if kind == "hive_active":
		for effect in effects.duplicate():
			if effect.kind == kind: effects.erase(effect)
	if kind == "slow":
		for effect in effects.duplicate():
			if effect.kind == kind and is_equal_approx(float(effect.amount), amount):
				duration = maxf(duration, float(effect.remaining))
				effects.erase(effect)
	effects.append({"kind":kind,"remaining":duration,"amount":amount,"interval":interval,"until_tick":interval,"blocked":blocked.duplicate()})
	actor["status_effects"] = effects
	return true

static func movement_multiplier(actor: Dictionary) -> float:
	if active(actor, "root") or active(actor, "stun"): return 0.0
	var multiplier := 1.0
	for effect in actor.get("status_effects", []):
		if effect.kind == "slow": multiplier = minf(multiplier, 1.0-clampf(float(effect.amount),0.0,1.0))
	return multiplier

static func damage(actor: Dictionary, amount: float) -> float:
	if active(actor,"invulnerability"): return 0.0
	var remaining := maxf(0.0,amount)
	var reduction := 0.0
	var effects: Array = actor.get("status_effects", [])
	for effect in effects:
		if effect.kind == "damage_reduction": reduction = maxf(reduction,clampf(float(effect.amount),0.0,1.0))
	remaining *= 1.0-reduction
	for effect in effects.duplicate():
		if effect.kind != "shield": continue
		var absorbed := minf(remaining,float(effect.amount))
		remaining -= absorbed
		effect.amount -= absorbed
		if effect.amount <= 0.0: effects.erase(effect)
	var before := float(actor.energy)
	actor.energy = maxf(0.0,before-remaining)
	return before-float(actor.energy)

static func tick(actor: Dictionary, delta: float) -> void:
	var effects: Array = actor.get("status_effects", [])
	for effect in effects.duplicate():
		if not effects.has(effect): continue
		var elapsed := minf(maxf(delta,0.0),float(effect.remaining))
		effect.remaining -= elapsed
		if effect.kind in ["damage_over_time", "heal_over_time"]:
			effect.until_tick -= elapsed
			while effect.until_tick <= 0.000001 and actor.energy > 0.0:
				if effect.kind == "damage_over_time": damage(actor,float(effect.amount))
				else: actor.energy = minf(float(actor.max_energy),float(actor.energy)+float(effect.amount))
				effect.until_tick += float(effect.interval)
		if effect.remaining <= 0.000001: effects.erase(effect)

static func can_move(actor: Dictionary) -> bool:
	return not active(actor, "root") and not active(actor, "stun")

static func can_act(actor: Dictionary, ability: bool = true) -> bool:
	return float(actor.get("energy", 0.0)) > 0.0 and not active(actor, "stun") and (not ability or not active(actor, "silence"))

static func can_target(actor: Dictionary) -> bool:
	return float(actor.get("energy", 0.0)) > 0.0 and not active(actor, "invisibility")
