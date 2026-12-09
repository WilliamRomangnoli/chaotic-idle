extends RefCounted
const TCG = preload("res://combat/rules/damage_calculator.gd")
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
static func execute(target: Dictionary, spec: Dictionary) -> bool:
	if target.is_empty() or float(target.get("energy", 0)) <= 0: return false
	if spec.get("requires_hive", false) and not STATUS.active(target,"hive_active"): return false
	var kind: String = str(spec.get("effect", ""))
	var amount: float = float(spec.get("amount", 0))
	if not is_finite(amount): return false
	match kind:
		"heal":
			if amount < 0: return false
			target.energy = minf(float(target.get("max_energy", 100)), float(target.energy) + amount)
			return true
		"damage":
			if amount < 0: return false
			if amount > 0.0 and target.get("gear_state", "") == "active":
				amount += float(TCG.RULES.gears.get(target.get("battlegear", ""), {}).get("incoming", 0))
			STATUS.damage(target, amount)
			return true
		"discipline":
			return STATUS.modify_discipline(target, str(spec.get("stat", "")), amount)
	return STATUS.apply(target, kind, float(spec.get("duration", 0)), amount, float(spec.get("interval", 1)), spec.get("blocked", []))
