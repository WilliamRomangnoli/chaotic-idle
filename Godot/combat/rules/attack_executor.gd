extends RefCounted
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
## Routes attack geometry to category executors; preserves the existing public API.
const DIRECTIONAL = preload("res://combat/executors/directional_executor.gd")
const HOMING = preload("res://combat/executors/homing_executor.gd")
const MELEE = preload("res://combat/executors/melee_executor.gd")
const AREA = preload("res://combat/executors/area_executor.gd")
const CONE = preload("res://combat/executors/cone_executor.gd")
const ZONE = preload("res://combat/executors/zone_executor.gd")
const UTILITY = preload("res://combat/executors/utility_executor.gd")

static func evaluate(a: Dictionary, age: float, caster_position: Vector2, target_position: Vector2) -> Dictionary:
	var card: int = a.card
	match PARAMS.kind(card):
		"split","wave","projectile":
			return DIRECTIONAL.evaluate(a, age, caster_position, target_position)
		"homing":
			return HOMING.evaluate(a, age, caster_position, target_position)
		"melee","lunge","basic":
			return MELEE.evaluate(a, age, caster_position, target_position)
		"radial":
			var spec := PARAMS.execution(card)
			var delay := float(spec["delay"])
			var duration := float(spec["duration"])
			if age < delay: return {"hit":false,"done":false,"retreat":false}
			var radius := float(spec["radius"])
			var front := radius * clampf((age-delay)/duration,0.0,1.0)
			var distance := target_position.distance_to(Vector2(a.origin))
			var hit := distance <= radius and absf(distance-front) <= 24.0
			return {"hit":hit,"done":age >= delay+duration,"retreat":false}
		"area":
			return AREA.evaluate(a, age, caster_position, target_position)
		"sweep","fan","cone":
			return CONE.evaluate(a, age, caster_position, target_position)
		"barrier","periodic":
			return ZONE.evaluate(a, age, caster_position, target_position)
		"retreat":
			return UTILITY.evaluate(a, age, caster_position, target_position)
	return {"hit":false,"done":true,"retreat":false}
