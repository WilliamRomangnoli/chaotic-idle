extends RefCounted
## Cone attack geometry. The caller owns damage and lifetime.
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func evaluate(a: Dictionary, age: float, _caster_position: Vector2, target_position: Vector2) -> Dictionary:
	var card: int = a.card
	var offset: Vector2 = target_position - a.origin
	var direction: Vector2 = a.dir
	var hit := false
	var done := false
	var retreat := false
	match ATTACK_PARAMS.kind(card):
		"sweep":
			if age < 0.15: return {"hit":false,"done":false,"retreat":false}
			var reach := ATTACK_PARAMS.cone_range(card)
			var progress := minf(1.0,(age-0.15)/float(ATTACK_PARAMS.execution(card).get("duration", 0.65)))
			var along := offset.dot(direction)
			var width := maxf(15.0,along*tan(deg_to_rad(30.0)))
			hit=along>=0 and along<=reach and absf(along-reach*progress)<=45 and absf(offset.cross(direction))<=width
			done=progress>=1.0
		"fan":
			if age < ATTACK_PARAMS.PROJECTILE_DELAY: return {"hit":false,"done":false,"retreat":false}
			var d := minf(ATTACK_PARAMS.POWER_PULSE_RANGE,(age-ATTACK_PARAMS.PROJECTILE_DELAY)*ATTACK_PARAMS.POWER_PULSE_SPEED)
			for j in ATTACK_PARAMS.POWER_PULSE_RAYS:
				if offset.distance_to(direction.rotated(deg_to_rad(-30+j*10))*(30+d)) <= ATTACK_PARAMS.POWER_PULSE_HIT_RADIUS: hit=true
			done=d>=ATTACK_PARAMS.POWER_PULSE_RANGE
		"cone":
			if age < 0.4: return {"hit":false,"done":false,"retreat":false}
			hit=offset.length()<=260 and offset.dot(direction)>=offset.length()*cos(deg_to_rad(30))
			done=true
		_:
			return {"hit":false,"done":true,"retreat":false}
	return {"hit":hit,"done":done,"retreat":retreat}
