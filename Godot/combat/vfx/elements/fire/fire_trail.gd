extends Node2D
const DEPTH = preload("res://combat/vfx/perspective.gd")
# Cosmetic only; world-space particles survive the projectile.
var source: Variant
var particles: Array[Dictionary] = []
var previous := Vector2.ZERO
var heading := Vector2.RIGHT
var accumulator := 0.0
var initialized := false
var rng := RandomNumberGenerator.new()
var limit := 72
func _ready() -> void:
	z_index = 49
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.randomize()
	if OS.has_feature("web") or OS.has_feature("mobile"):
		limit = 36
func follow(node: Node2D) -> void:
	source = node
func _process(delta: float) -> void:
	if is_instance_valid(source) and not source.is_queued_for_deletion():
		var point: Vector2 = to_local(source.to_global(source._projectile_ground() + DEPTH.lift(source._projectile_height())))
		if not initialized:
			previous = point
			heading = source.direction.normalized()
			initialized = true
		var movement := point - previous
		if movement.length_squared() > 0.01:
			heading = movement.normalized()
		accumulator += delta
		var interval := 0.018 if limit > 36 else 0.035
		while accumulator >= interval:
			accumulator -= interval
			var at := previous.lerp(point, clampf(1.0 - accumulator / maxf(delta, 0.001), 0.0, 1.0))
			for kind in range(3):
				if particles.size() >= limit: break
				var side := heading.orthogonal()
				var velocity := -heading * rng.randf_range(18.0, 48.0) + side * rng.randf_range(-20.0, 20.0)
				if kind == 2: velocity += Vector2(0, -18)
				particles.append({"p": at - heading * 32.0 + side * rng.randf_range(-5.0,5.0), "v": velocity, "age": 0.0, "life": [0.28,0.48,0.62][kind], "kind": kind, "phase": rng.randf_range(0,TAU), "heading": heading})
		previous = point
	for i in range(particles.size()-1,-1,-1):
		var p := particles[i]
		p.age += delta
		if p.age >= p.life:
			particles.remove_at(i)
			continue
		p.p += (p.v + p.heading.orthogonal() * sin(p.phase + p.age * 19.0) * 17.0) * delta
	if not is_instance_valid(source) and particles.is_empty():
		queue_free()
	queue_redraw()
func _draw() -> void:
	for p in particles:
		var t: float = p.age / p.life
		var pos: Vector2 = p.p.snapped(Vector2(2,2))
		var fade := 1.0-t
		if p.kind == 0:
			var size := Vector2(32,19) * (1.0-t*0.7)
			draw_set_transform(pos, p.heading.angle() + 0.14*sin(p.phase + t*7.0))
			draw_colored_polygon(PackedVector2Array([Vector2(-size.x*0.65,0), Vector2(-size.x*0.2,-size.y*(0.45+0.13*sin(p.phase+t*9.0))), Vector2(size.x*0.35,-size.y*0.5), Vector2(size.x*0.5,0), Vector2(size.x*0.25,size.y*0.5), Vector2(-size.x*0.25,size.y*0.35)]), Color(0.85,0.16,0.035,fade*0.95))
			draw_rect(Rect2(-size*0.25,size*0.5), Color(1.0,0.65,0.12,fade))
			draw_set_transform(Vector2.ZERO)
		elif p.kind == 1:
			draw_rect(Rect2(pos,Vector2(2,2)),Color(1.0,0.62+0.3*fade,0.16,fade))
		else:
			var size := Vector2(12,9)*(1.0+t)
			var smoke_color := Color(0.22,0.19,0.17,fade*fade*0.46)
			draw_rect(Rect2(pos-size*0.5+Vector2(2,0),size-Vector2(4,0)),smoke_color)
			draw_rect(Rect2(pos-size*0.5+Vector2(0,2),Vector2(2,size.y-4)),smoke_color)
			draw_rect(Rect2(pos+Vector2(size.x*0.5-2,-size.y*0.5+2),Vector2(2,size.y-4)),smoke_color)
