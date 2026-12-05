extends RefCounted
const QUALITY = preload("res://combat/vfx/quality.gd")
## Visual-only helpers. Positions are local to the supplied parent.
const SPRITE_EFFECT = preload("res://combat/vfx/sprite_effect.gd")
const PARTICLES = preload("res://combat/effects/elemental_vfx.gd")
const LIGHT_TEXTURE = preload("res://world/visual/soft_light.png")
static func sprite_effect(parent: Node2D, texture: Texture2D, at: Vector2, grid: Vector2i, frames: int, duration: float, size: Vector2 = Vector2.ONE, offset: Vector2 = Vector2.ZERO, layer: int = 0, velocity: Vector2 = Vector2.ZERO, height_peak: float = 0.0, shadow_radius: float = 0.0) -> Node2D:
	if texture == null or grid.x < 1 or grid.y < 1 or duration <= 0.0:
		return null
	var effect = SPRITE_EFFECT.new()
	effect.position = at
	effect.duration = duration
	effect.frames = clampi(frames, 1, grid.x * grid.y)
	effect.velocity = velocity
	effect.base_offset = offset
	effect.height_peak = height_peak
	effect.shadow_radius = shadow_radius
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

const PROFILES = preload("res://combat/vfx/particle_profile.gd")
## Anchor stays on ground; only the cosmetic child is projected.
static func elemental_burst(parent: Node2D, at: Vector2, heading: Vector2, element: String, height: float = 0.0, count: int = 12) -> CPUParticles2D:
	var profile := PROFILES.profile(element)
	var budget := QUALITY.budget(16, 24, 32)
	var p := PARTICLES.burst(parent, heading, clampi(count, 1, budget), 0.45, profile["tint"], profile["speed"], Vector2(1, 2), 65.0, profile["gravity"])
	p.position = at + preload("res://combat/vfx/perspective.gd").lift(height)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return p

const TRAIL = preload("res://combat/vfx/projectile_trail.gd")
static func trail(parent: Node2D, element: String) -> Node2D:
	var effect = TRAIL.new()
	effect.configure(element)
	parent.add_child(effect)
	return effect

const DISSIPATION = preload("res://combat/vfx/projectile_dissipation.gd")
## at is local to parent; reason must come from the caller, never inferred as a hit.
static func dissipate(parent: Node2D, at: Vector2, element: String, reason: String, heading: Vector2 = Vector2.RIGHT) -> Node2D:
	if not is_instance_valid(parent) or parent.is_queued_for_deletion(): return null
	if reason not in ["hit", "intercepted", "range", "natural"]: reason = "natural"
	var count := 0
	for child in parent.get_children():
		if child.get_script() != DISSIPATION: continue
		count += 1
		if child.available:
			child.position = at
			child.configure(element, reason, heading)
			return child
	var limit := QUALITY.budget(12, 18, 24)
	if count >= limit: return null
	var effect = DISSIPATION.new()
	effect.position = at
	effect.configure(element, reason, heading)
	parent.add_child(effect)
	return effect

static func element_for_card(data: Dictionary) -> String:
	var elements: Dictionary = data.get("damage", {}).get("elements", {})
	var best := "neutral"
	var weight := -1.0
	for element in ["fire", "earth", "water", "air"]:
		if elements.has(element) and float(elements[element]) > weight:
			best = element
			weight = float(elements[element])
	return best
