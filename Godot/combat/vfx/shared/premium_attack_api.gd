extends RefCounted
## Opt-in facade for new premium attacks. All coordinates are parent-local.
const VFX = preload("res://combat/vfx/vfx_manager.gd")
const QUALITY = preload("res://combat/vfx/quality.gd")
const DEPTH = preload("res://combat/vfx/shared/premium_depth.gd")
const PROJECTION = preload("res://combat/vfx/perspective.gd")

static func frame_at(age: float, duration: float, frames: int, looping: bool = false) -> int:
	var count := maxi(1, frames)
	var t := maxf(0.0, age) / maxf(0.001, duration)
	return posmod(floori(t * count), count) if looping else clampi(floori(t * count), 0, count - 1)

static func draw_atlas(canvas: Node2D, texture: Texture2D, at: Vector2, size: Vector2, grid: Vector2i, frame: int, opacity: float = 1.0) -> void:
	if texture == null or grid.x < 1 or grid.y < 1: return
	var idx := clampi(frame, 0, grid.x * grid.y - 1)
	var cell := texture.get_size() / Vector2(grid)
	var source := Rect2(Vector2(idx % grid.x, floori(float(idx) / grid.x)) * cell, cell)
	canvas.draw_texture_rect_region(texture, Rect2(at - size * 0.5, size), source, Color(1, 1, 1, clampf(opacity, 0.0, 1.0)))

static func shadow(canvas: Node2D, ground: Vector2, height: float, radius: float, opacity: float = 0.25) -> void:
	if radius <= 0.0: return
	canvas.draw_set_transform(ground, 0.0, PROJECTION.shadow_scale(height))
	canvas.draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, clampf(opacity / (1.0 + maxf(height, 0.0) / 80.0), 0.0, 1.0)))
	canvas.draw_set_transform(Vector2.ZERO)

static func burst(parent: Node2D, ground: Vector2, heading: Vector2, config: Dictionary) -> CPUParticles2D:
	if not is_instance_valid(parent) or parent.is_queued_for_deletion(): return null
	var count := clampi(int(config.get("particles", 12)), 0, QUALITY.budget(8, 16, 32))
	if count == 0: return null
	return VFX.elemental_burst(parent, ground, heading, str(config.get("element", "neutral")), float(config.get("height", 0.0)), count)

## Call only from the existing authoritative outcome handler, once per event.
static func finish(parent: Node2D, ground: Vector2, heading: Vector2, reason: String, config: Dictionary) -> Node2D:
	if reason not in ["hit", "intercepted", "range", "natural"]: return null
	return VFX.dissipate(parent, ground, str(config.get("element", "neutral")), reason, heading)

static func light(parent: Node2D, tint: Color, size: float, energy: float, duration: float) -> PointLight2D:
	if not is_instance_valid(parent) or parent.is_queued_for_deletion() or QUALITY.level() == 0 or duration <= 0.0: return null
	var lamp := VFX.light(parent, tint, size)
	lamp.energy = maxf(0.0, energy)
	var tween := lamp.create_tween()
	tween.tween_property(lamp, "energy", 0.0, duration)
	tween.tween_callback(lamp.queue_free)
	return lamp
