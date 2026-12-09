extends RefCounted
## Melee attack geometry. The caller owns damage and lifetime.
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func evaluate(a: Dictionary, age: float, caster_position: Vector2, target_position: Vector2) -> Dictionary:
	var card: int = a.card
	var offset: Vector2 = target_position - a.origin
	var direction: Vector2 = a.dir
	var hit := false
	var done := false
	var retreat := false
	match ATTACK_PARAMS.kind(card):
		"melee","lunge":
			if age < (0.20 if ATTACK_PARAMS.kind(card)=="lunge" else 0.35): return {"hit":false,"done":false,"retreat":false}
			hit=target_position.distance_to(caster_position)<=ATTACK_PARAMS.MELEE_RADIUS
			done=true
		_:
			if ATTACK_PARAMS.kind(card) != "basic": return {"hit":false,"done":true,"retreat":false}
			var spec: Array = [0.1,52,71.5]
			if age < spec[0]: return {"hit":false,"done":false,"retreat":false}
			hit=offset.distance_to(direction*spec[1])<=spec[2]; done=true
	return {"hit":hit,"done":done,"retreat":retreat}
