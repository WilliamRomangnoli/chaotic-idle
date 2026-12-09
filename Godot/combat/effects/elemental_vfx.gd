extends RefCounted
## Cosmetic particle helper, independent of damage and card IDs.
static func burst(parent: Node2D, heading: Vector2, count: int, duration: float, tint: Color, speed: Vector2, size: Vector2, spread: float, gravity: Vector2, additive: bool = false) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.amount = count
	p.lifetime = duration
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = heading.normalized()
	p.spread = spread
	p.gravity = gravity
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	p.color = tint
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = mat
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.emitting = true
	return p
