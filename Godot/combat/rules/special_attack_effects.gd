extends RefCounted
const TCG = preload("res://combat/rules/damage_calculator.gd")
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
static func resolve(actor: Dictionary, target: Dictionary, specs: Array) -> Array:
	var labels: Array = []
	for spec in specs:
		var elements: Array = actor.get("elements", TCG.profile(actor.creature).elements.duplicate())
		actor["elements"] = elements
		if spec.has("element") and not spec.element in elements: continue
		if spec.has("check") and TCG.discipline(actor, str(spec.check[0])) < float(spec.check[1]): continue
		if spec.has("challenge") and TCG.discipline(actor, str(spec.challenge[0])) - TCG.discipline(target, str(spec.challenge[0])) < float(spec.challenge[1]): continue
		match str(spec.op):
			"heal":
				preload("res://combat/status_effects/effect_executor.gd").execute(actor, {"effect":"heal", "amount":spec.amount})
			"destroy_gear":
				if target.get("gear_state") == "active":
					target.gear_state = "destroyed"
					target.max_energy = maxf(0.0,float(target.max_energy)-float(target.get("gear_energy",0)))
					target.gear_energy = 0.0
					target.energy = minf(float(target.energy),float(target.max_energy))
					actor["gear_intimidate"] = {}
					labels.append("GEAR DESTROYED")
			"restore_gear":
				if actor.get("gear_state") == "destroyed" and actor.get("gear_consumed", false) and float(actor.get("energy",0)) > 0:
					actor.gear_state = "active"
					actor["gear_consumed"] = false
					actor.gear_energy = float(actor.get("gear_restore_energy",0))
					actor.erase("gear_restore_energy")
					actor.max_energy += actor.gear_energy
					target["gear_intimidate"] = TCG.RULES.gears.get(actor.get("battlegear",""),{}).get("intimidate",{}).duplicate()
					labels.append("GEAR RESTORED")
			"reduce_all":
				for stat in ["power","courage","wisdom","speed"]: STATUS.modify_discipline(target,stat,-float(spec.amount))
				labels.append("DISCIPLINES -"+str(spec.amount))
			"lose_element":
				elements.erase(spec.element)
				labels.append("CASTER LOST "+str(spec.element).to_upper())
			"generic_mugic_only":
				for player in [actor,target]: STATUS.apply(player,"generic_mugic_only",float(spec.duration))
				labels.append("GENERIC MUGIC ONLY")
			"shuffle_decks":
				actor["shuffle_decks_pending"] = true
				labels.append("DECKS SHUFFLED")
	return labels
