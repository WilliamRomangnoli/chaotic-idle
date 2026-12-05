extends RefCounted
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

static func directional_intercept(hits: Array, clock: float, previous: Vector2, current: Vector2, delta: float) -> bool:
	for attack in hits:
		var card: int = int(attack.card)
		var age: float = clock - float(attack.start)
		var origin: Vector2 = attack.origin
		var heading: Vector2 = attack.dir
		if card == 1:
			for j in range(ATTACK_PARAMS.ROCK_PULSE_COUNT):
				var pulse_age: float = ATTACK_PARAMS.ROCK_FIRST_PULSE + j * ATTACK_PARAMS.ROCK_PULSE_INTERVAL
				if age >= pulse_age and age - delta <= pulse_age:
					var a := previous - origin
					var b := current - origin
					if ATTACK_PARAMS.rock_contains(a, heading, j) or ATTACK_PARAMS.rock_contains(b, heading, j): return true
					var band := ATTACK_PARAMS.rock_band(heading, j)
					for edge in range(4):
						if Geometry2D.segment_intersects_segment(a, b, band[edge], band[(edge+1)%4]) != null: return true
		elif card == 50:
			if age < ATTACK_PARAMS.RIP_START or age - delta > ATTACK_PARAMS.RIP_END:
				continue
			var u0: float = clampf((age-delta-ATTACK_PARAMS.RIP_START)/ATTACK_PARAMS.RIP_TRAVEL,0.0,1.0)
			var u1: float = clampf((age-ATTACK_PARAMS.RIP_START)/ATTACK_PARAMS.RIP_TRAVEL,0.0,1.0)
			var reach: float = float(attack.distance)
			for sign_value in [-1.0,1.0]:
				var lateral: Vector2 = heading.orthogonal()*minf(ATTACK_PARAMS.RIP_CURVE,reach*ATTACK_PARAMS.RIP_CURVE/ATTACK_PARAMS.RIP_REFERENCE_RANGE)*float(sign_value)
				var r0: Vector2 = origin+heading*reach*u0+lateral*sin(PI*u0)-previous
				var r1: Vector2 = origin+heading*reach*u1+lateral*sin(PI*u1)-current
				var motion: Vector2 = r1-r0
				var u: float = clampf(-r0.dot(motion)/motion.length_squared(),0.0,1.0) if motion.length_squared()>0.0001 else 0.0
				if (r0+motion*u).length()<=ATTACK_PARAMS.INTERCEPT_RADIUS: return true
		elif card == 4 or card == 9:
			var speed: float = ATTACK_PARAMS.POWER_PULSE_SPEED if card == 4 else ATTACK_PARAMS.FLASHWARP_SPEED
			var limit: float = ATTACK_PARAMS.POWER_PULSE_RANGE if card == 4 else ATTACK_PARAMS.FLASHWARP_RANGE
			if age < ATTACK_PARAMS.PROJECTILE_DELAY or age - delta > ATTACK_PARAMS.PROJECTILE_DELAY + limit / speed:
				continue
			var d0: float = clampf((age - delta - ATTACK_PARAMS.PROJECTILE_DELAY) * speed, 0.0, limit)
			var d1: float = clampf((age - ATTACK_PARAMS.PROJECTILE_DELAY) * speed, 0.0, limit)
			for j in range(ATTACK_PARAMS.POWER_PULSE_RAYS if card == 4 else 1):
				var ray: Vector2 = heading.rotated(deg_to_rad(-30.0 + j * 10.0)) if card == 4 else heading
				var r0: Vector2 = origin + ray * (ATTACK_PARAMS.PROJECTILE_OFFSET + d0) - previous
				var r1: Vector2 = origin + ray * (ATTACK_PARAMS.PROJECTILE_OFFSET + d1) - current
				var motion: Vector2 = r1 - r0
				var u: float = clampf(-r0.dot(motion) / motion.length_squared(), 0.0, 1.0) if motion.length_squared() > 0.0001 else 0.0
				if (r0 + motion * u).length() <= ATTACK_PARAMS.INTERCEPT_RADIUS:
					return true
	return false

static func vine_blocks(hits: Array, clock: float, previous: Vector2, current: Vector2) -> bool:
	for attack in hits:
		if int(attack.card) != 44: continue
		var age: float = clock-float(attack.start)
		if age < ATTACK_PARAMS.VINE_START or age >= ATTACK_PARAMS.VINE_END: continue
		var heading: Vector2 = attack.dir
		var center: Vector2 = Vector2(attack.origin)+heading*float(attack.distance)
		var a: Vector2 = (previous-center).rotated(-heading.angle())
		var b: Vector2 = (current-center).rotated(-heading.angle())
		var rect := Rect2(-ATTACK_PARAMS.VINE_HALF_WIDTH,-ATTACK_PARAMS.VINE_HALF_LENGTH,ATTACK_PARAMS.VINE_HALF_WIDTH*2.0,ATTACK_PARAMS.VINE_HALF_LENGTH*2.0)
		if segment_hits_rect(a, b, rect): return true
	return false

static func segment_hits_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b): return true
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in range(4):
		if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i+1)%4]) != null: return true
	return false

static func blocks_projectile(hits: Array, clock: float, previous: Vector2, current: Vector2, delta: float, homing: bool) -> bool:
	# Barriers block both projectile types; only homing is intercepted by directional attacks.
	return vine_blocks(hits, clock, previous, current) or (homing and directional_intercept(hits, clock, previous, current, delta))


static func wall_blocks(walls: Array, clock: float, a: Vector2, b: Vector2, escape: bool = false) -> bool:
	for wall in walls:
		var heading: Vector2 = wall.dir
		var origin: Vector2 = wall.origin
		var p := (a-origin).rotated(-heading.angle())
		var q := (b-origin).rotated(-heading.angle())
		for j in range(ATTACK_PARAMS.ROCK_PULSE_COUNT):
			var age: float = clock-float(wall.start)-ATTACK_PARAMS.ROCK_FIRST_PULSE-j*ATTACK_PARAMS.ROCK_PULSE_INTERVAL
			if age < 0.0 or age >= 15.0: continue
			var rect := Rect2(j*70.0,-18.0,70.0,36.0)
			if escape and rect.has_point(p): continue
			if segment_hits_rect(p,q,rect): return true
	return false
