extends RefCounted
## Visual-only helpers. Positions are local to the supplied parent.
const SPRITE_EFFECT = preload("res://combat/vfx/sprite_effect.gd")
const PARTICLES = preload("res://combat/effects/elemental_vfx.gd")
const LIGHT_TEXTURE = preload("res://world/visual/soft_light.png")
static func sprite_effect(parent: Node2D, texture: Texture2D, at: Vector2, grid: Vector2i, frames: int, duration: float, size: Vector2 = Vector2.ONE, offset: Vector2 = Vector2.ZERO, layer: int = 0, velocity: Vector2 = Vector2.ZERO) -> Node2D:
	if texture == null or grid.x < 1 or grid.y < 1 or duration <= 0.0:
		return null
	var effect = SPRITE_EFFECT.new()
	effect.position = at
	effect.duration = duration
	effect.frames = clampi(frames, 1, grid.x * grid.y)
	effect.velocity = velocity
	effect.z_index = layer
	effect.z_as_relative = false
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.hframes = grid.x
	sprite.vframes = grid.y
	sprite.scale = size
	sprite.position = offset
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	effect.sprite = sprite
	effect.add_child(sprite)
	parent.add_child(effect)
	return effect
static func ground(parent: Node2D, texture: Texture2D, at: Vector2, grid: Vector2i, frames: int, duration: float) -> Node2D:
	return sprite_effect(parent, texture, at, grid, frames, duration, Vector2.ONE, Vector2.ZERO, -1)
static func light(parent: Node2D, tint: Color, size: float) -> PointLight2D:
	var lamp := PointLight2D.new()
	lamp.texture = LIGHT_TEXTURE
	lamp.texture_scale = maxf(0.01, size)
	lamp.color = tint
	lamp.energy = 0.0
	lamp.range_z_min = -20
	lamp.range_z_max = 10
	parent.add_child(lamp)
	return lamp
static func burst(parent: Node2D, heading: Vector2, tint: Color, count: int = 12) -> CPUParticles2D:
	return PARTICLES.burst(parent, heading, clampi(count, 1, 32), 0.35, tint, Vector2(15, 55), Vector2(1, 2), 45.0, Vector2(0, 30))
