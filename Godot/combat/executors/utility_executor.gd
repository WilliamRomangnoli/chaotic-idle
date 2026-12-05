extends RefCounted
## Utility attack geometry. The caller owns damage and lifetime.
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func evaluate(a: Dictionary, age: float, _caster_position: Vector2, target_position: Vector2) -> Dictionary:
	var card: int = a.card
	var offset: Vector2 = target_position - a.origin
	var _direction: Vector2 = a.dir
	var hit := false
	var done := false
	var retreat := false
	match ATTACK_PARAMS.kind(card):
		"retreat":
			if age < 0.4: return {"hit":false,"done":false,"retreat":false}
			hit=offset.length()<=ATTACK_PARAMS.QUICK_EXIT_RADIUS
			done=true
			retreat = true
		_:
			return {"hit":false,"done":true,"retreat":false}
	return {"hit":hit,"done":done,"retreat":retreat}
