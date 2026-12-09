extends RefCounted
## Area attack geometry. The caller owns damage and lifetime.
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func evaluate(a: Dictionary, age: float, _caster_position: Vector2, target_position: Vector2) -> Dictionary:
	var card: int = a.card
	var offset: Vector2 = target_position - a.origin
	var direction: Vector2 = a.dir
	var hit := false
	var done := false
	var retreat := false
	var spec := ATTACK_PARAMS.execution(card)
	if ATTACK_PARAMS.kind(card) != "area": return {"hit":false,"done":true,"retreat":false}
	if age < float(spec["delay"]): return {"hit":false,"done":false,"retreat":false}
	hit=offset.distance_to(direction*float(a.distance))<=float(spec["radius"])
	done=true
	return {"hit":hit,"done":done,"retreat":retreat}
