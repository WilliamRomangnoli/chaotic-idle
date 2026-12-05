extends RefCounted
## Homing attack geometry. The caller owns damage and lifetime.
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func evaluate(a: Dictionary, age: float, _caster_position: Vector2, target_position: Vector2) -> Dictionary:
	var card: int = a.card
	var offset: Vector2 = target_position - a.origin
	var direction: Vector2 = a.dir
	var hit := false
	var done := false
	var retreat := false
	match ATTACK_PARAMS.kind(card):
		"homing":
			if age < ATTACK_PARAMS.PROJECTILE_DELAY: return {"hit":false,"done":false,"retreat":false}
			var limit := ATTACK_PARAMS.projectile_range(card)
			var d := minf(limit,(age-ATTACK_PARAMS.PROJECTILE_DELAY)*ATTACK_PARAMS.projectile_speed(card))
			var turn := clampf(direction.angle_to(offset),-PI/3.0,PI/3.0)
			direction=direction.rotated(turn*minf(1.0,d/160.0))
			hit=offset.distance_to(direction*(30+d))<=ATTACK_PARAMS.PROJECTILE_HIT_RADIUS; done=d>=limit
		_:
			return {"hit":false,"done":true,"retreat":false}
	return {"hit":hit,"done":done,"retreat":retreat}
