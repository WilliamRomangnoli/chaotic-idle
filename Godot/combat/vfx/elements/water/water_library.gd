extends RefCounted
const QUALITY = preload("res://combat/vfx/elements/water/water_quality.gd")
const PROJECTILE = preload("res://combat/vfx/elements/water/water_projectile.gd")
const FIELD = preload("res://combat/vfx/elements/water/water_field.gd")
const IMPACT = preload("res://combat/vfx/elements/water/water_rip_impact.gd")
# All positions passed to this API are global. No damage or collision logic.
static func projectile(parent: Node2D, point: Vector2) -> Node2D:
	if not is_instance_valid(parent): return null
	var fx = PROJECTILE.new()
	parent.add_child(fx)
	fx.global_position = point
	return fx
static func field(parent: Node2D, kind: String, point: Vector2, direction: Vector2, distance: float, radius: float, duration: float) -> Node2D:
	if not is_instance_valid(parent): return null
	if kind not in ["wave","stream","vortex","area"]: return null
	var fx = FIELD.new()
	fx.kind = kind
	fx.heading = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	fx.distance = maxf(0.0,distance)
	fx.radius = maxf(1.0,radius)
	fx.duration = maxf(0.05,duration)
	parent.add_child(fx)
	fx.global_position = point
	return fx
static func impact(parent: Node2D, point: Vector2) -> Node2D:
	if not is_instance_valid(parent): return null
	var cap := QUALITY.impact_cap()
	var count := 0
	for child in parent.get_children():
		if child.has_meta("water_rip_impact"): count += 1
	if count >= cap: return null
	var fx = IMPACT.new()
	parent.add_child(fx)
	fx.global_position = point
	return fx
