extends RefCounted
## Screen-space ground coordinates with independent virtual height.
const PROJECTION = preload("res://combat/vfx/perspective.gd")
const GROUND_RATIO := 0.70710678
static func lateral(heading: Vector2) -> Vector2:
	var world := Vector2(heading.x, heading.y / GROUND_RATIO).normalized()
	return Vector2(-world.y, world.x * GROUND_RATIO)
static func project(ground: Vector2, height: float) -> Vector2:
	return ground + PROJECTION.lift(height)
static func ring_point(center: Vector2, side: Vector2, radius: float, height: float, phase: float) -> Vector2:
	return project(center + side * cos(phase) * radius, height + sin(phase) * radius)
