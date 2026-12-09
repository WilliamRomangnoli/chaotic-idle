extends RefCounted
## Directional attack geometry. The caller owns damage and lifetime.
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func evaluate(a: Dictionary, age: float, _caster_position: Vector2, target_position: Vector2) -> Dictionary:
	var card: int = a.card
	if card == 5:
		if age < 0.25: return {"hit":false,"done":false,"retreat":false}
		var length := clampf((age-0.25)*420.0,0.0,450.0)
		var beam_offset: Vector2 = target_position - _caster_position
		var forward: float = beam_offset.dot(a.dir)
		var contact: bool = age < 1.75 and forward >= 0.0 and forward <= length and absf(beam_offset.cross(a.dir)) <= 24.0
		return {"hit":contact,"done":age>=1.75,"retreat":false}
	var offset: Vector2 = target_position - a.origin
	var direction: Vector2 = a.dir
	var hit := false
	var done := false
	var retreat := false
	match ATTACK_PARAMS.kind(card):
		"split":
			if age < 0.15: return {"hit":false,"done":false,"retreat":false}
			var u := minf(1.0,(age-0.15)/0.65)
			var center := direction*float(a.distance)*u
			hit=offset.distance_to(center)<=32.0
			done=u>=1.0
			if done: hit=offset.distance_to(center)<=55.0
		"wave":
			while a.next < ATTACK_PARAMS.ROCK_PULSE_COUNT and age >= ATTACK_PARAMS.ROCK_FIRST_PULSE+a.next*ATTACK_PARAMS.ROCK_PULSE_INTERVAL:
				hit = ATTACK_PARAMS.rock_contains(offset, direction, int(a.next))
				a.next += 1
				if hit: break
			done = a.next >= ATTACK_PARAMS.ROCK_PULSE_COUNT
		"projectile":
			if age < ATTACK_PARAMS.projectile_delay(card): return {"hit":false,"done":false,"retreat":false}
			var limit := ATTACK_PARAMS.projectile_range(card)
			var d := minf(limit,(age-ATTACK_PARAMS.projectile_delay(card))*ATTACK_PARAMS.projectile_speed(card))
			hit=offset.distance_to(direction*(30+d))<=float(ATTACK_PARAMS.execution(card).get("hit_radius", ATTACK_PARAMS.PROJECTILE_HIT_RADIUS)); done=d>=limit
		_:
			return {"hit":false,"done":true,"retreat":false}
	return {"hit":hit,"done":done,"retreat":retreat}
