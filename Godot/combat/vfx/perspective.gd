extends RefCounted
## Visual projection only; world XY remains unchanged.
const HEIGHT_AXIS := Vector2(-0.5, -1.0)
const DIM = preload("res://world/visual/tibia_dimensions.gd")
const WORLD_ZOOM := DIM.WORLD_ZOOM
const ARENA_ZOOM := DIM.ARENA_ZOOM
static func lift(height: float) -> Vector2:
	return HEIGHT_AXIS * maxf(height, 0.0)
static func arc_height(progress: float, peak: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return 4.0 * t * (1.0 - t) * maxf(peak, 0.0)
static func shadow_scale(height: float) -> Vector2:
	return Vector2(1.0, 0.42) * (1.0 + maxf(height, 0.0) / 180.0)
