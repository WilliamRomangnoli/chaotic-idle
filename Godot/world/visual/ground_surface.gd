extends RefCounted
const NORTH = preload("res://world/visual/rebuild_remastered/north_geometry.gd")
## Conservative geometry classification; unknown maps use solid fallback.
static func classify(at: Vector2, cordac: bool) -> String:
	if not cordac:
		return "solid"
	if not Rect2(Vector2.ZERO, Vector2(4096, 4096)).has_point(at):
		return "blocked"
	if NORTH.north_blocked(at):
		return "blocked"
	var d := at - Vector2(2048, 1455)
	var a := atan2(d.y / 334.8, d.x / 388.8)
	var rough: float = 13.0*sin(5.0*a+0.3)+12.0*sin(9.0*a+1.4)+6.0*sin(19.0*a-0.8)
	if Vector2(d.x/(409.8+rough/2.0), d.y/(355.8+0.425*rough)).length_squared() < 1.0:
		return "water"
	return "solid"
