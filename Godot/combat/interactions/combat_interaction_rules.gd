extends RefCounted
const GEAR_MANAGER = preload("res://battlegears/battlegear_manager.gd")
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func can_attack(caster: Dictionary, target: Dictionary, card: int) -> bool:
	return STATUS.can_act(caster, card != -1) and can_track(target, card)

static func can_track(target: Dictionary, card: int) -> bool:
	return not ATTACK_PARAMS.is_homing(card) or STATUS.can_target(target)

static func can_dash(actor: Dictionary) -> bool:
	return float(actor.get("energy", 0.0)) > 0.0 and GEAR_MANAGER.allows_movement(actor) and STATUS.can_move(actor) and STATUS.movement_multiplier(actor) > 0.0
