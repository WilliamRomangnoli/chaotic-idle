extends RefCounted
## Zone attack geometry. The caller owns damage and lifetime.
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func evaluate(a: Dictionary, age: float, _caster_position: Vector2, target_position: Vector2) -> Dictionary:
	var card: int = a.card
	var offset: Vector2 = target_position - a.origin
	var direction: Vector2 = a.dir
	var hit := false
	var done := false
	var retreat := false
	match ATTACK_PARAMS.kind(card):
		"barrier":
			if age < ATTACK_PARAMS.VINE_START: return {"hit":false,"done":false,"retreat":false}
			var relative: Vector2 = offset-direction*float(a.distance)
			hit=not bool(a.zone_hit) and age<ATTACK_PARAMS.VINE_END and absf(relative.dot(direction))<=ATTACK_PARAMS.VINE_HALF_WIDTH and absf(relative.cross(direction))<=ATTACK_PARAMS.VINE_HALF_LENGTH
			done=age>=ATTACK_PARAMS.VINE_END
		"periodic":
			if age < ATTACK_PARAMS.TORRENT_START: return {"hit":false,"done":false,"retreat":false}
			hit=offset.distance_to(direction*float(a.distance))<=ATTACK_PARAMS.area_radius(card)
			done=age>=ATTACK_PARAMS.TORRENT_END
			if ATTACK_PARAMS.kind(card) == "periodic":
				hit = hit and int(a.next)<ATTACK_PARAMS.TORRENT_TICK_COUNT and age>=ATTACK_PARAMS.TORRENT_START+float(a.next)*ATTACK_PARAMS.TORRENT_TICK_INTERVAL and age<ATTACK_PARAMS.TORRENT_END
				while int(a.next)<ATTACK_PARAMS.TORRENT_TICK_COUNT and age>=ATTACK_PARAMS.TORRENT_START+float(a.next)*ATTACK_PARAMS.TORRENT_TICK_INTERVAL:
					a.next += 1
		_:
			return {"hit":false,"done":true,"retreat":false}
	return {"hit":hit,"done":done,"retreat":retreat}
