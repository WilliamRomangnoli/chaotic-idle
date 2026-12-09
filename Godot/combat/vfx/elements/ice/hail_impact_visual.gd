extends Node2D
## Cosmetic ground and impact layers; no combat callbacks.
const Atlas = preload("res://combat/vfx/elements/ice/ice_animation.gd")
var effects: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var reduced: bool = false
var hits: int = 0
var age: float = 0.0
var active: bool = false
var radius: float = 80.0
var ground: Sprite2D
var motes: Array[Dictionary] = []
var shards: Array[Dictionary] = []
var crystals: Array[Dictionary] = []
var rain_end: float = -1.0
var depth_host: Node2D
var external_nodes: Array[Node2D] = []

func _exit_tree() -> void:
	_clear_external()

func _clear_external() -> void:
	for node in external_nodes:
		if is_instance_valid(node):
			node.queue_free()
	external_nodes.clear()

func end_rain() -> void:
	rain_end = age

func _ground_fade() -> float:
	var out: float = 1.0 if rain_end < 0.0 else 1.0 - smoothstep(0.35, 1.45, age - rain_end)
	return smoothstep(0.0, 0.45, age) * out

func reset() -> void:
	_clear_external()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	effects.clear()
	crystals.clear()
	active = false
	ground = null
	motes.clear()
	shards.clear()
	queue_redraw()

func begin(point: Vector2, area_radius: float, low_quality: bool) -> void:
	reset()
	global_position = point
	radius = maxf(1.0, area_radius)
	reduced = low_quality
	rng.seed = 73
	hits = 0
	age = 0.0
	rain_end = -1.0
	depth_host = null
	var ancestor: Node = get_parent()
	while ancestor != null:
		if ancestor is Node2D and ancestor.y_sort_enabled:
			depth_host = ancestor
			break
		ancestor = ancestor.get_parent()
	active = true
	ground = _sprite("frozen_ground", 16, Vector2.ZERO, Vector2(radius / 48.0, radius / 48.0), true)
	ground.z_index = -1
	ground.modulate.a = 0.0
	for i in range(28 if reduced else 64):
		motes.append({"angle": rng.randf_range(0.0, TAU), "r": sqrt(rng.randf_range(0.08, 1.0)), "speed": rng.randf_range(0.4, 1.2), "phase": rng.randf_range(0.0, TAU), "size": rng.randf_range(1.0, 3.0)})

func _sprite(key: String, frames: int, point: Vector2, size: Vector2, loop: bool = false, depth: bool = false) -> Sprite2D:
	var s = Atlas.new()
	if depth and is_instance_valid(depth_host):
		depth_host.add_child(s)
		s.global_position = to_global(point)
		external_nodes.append(s)
	else:
		add_child(s)
		s.position = point
	s.scale = size
	s.play_sheet(key, frames, loop)
	return s

func _burst(key: String, frames: int, point: Vector2, size: Vector2) -> void:
	var s: Sprite2D = _sprite(key, frames, point, size, false, true)
	effects.append({"node": s, "left": float(frames) / 24.0})

func land(point: Vector2, strength: float) -> void:
	if not active:
		return
	hits += 1
	var p: Vector2 = to_local(point)
	var s: float = clampf(strength, 0.5, 1.4)
	if effects.size() < (7 if reduced else 12):
		_burst("impact_large" if s > 1.0 else "impact_small", 16, p, Vector2.ONE * s * 0.30)
	if s > 1.20 and hits % 7 == 0 and effects.size() < 8:
		_burst("ice_explosion", 24, p, Vector2.ONE * s * 0.22)
	_scatter(p, s, 3 if reduced else 5)
	if hits % (7 if reduced else 6) == 0:
		var crystal: Sprite2D = _sprite("crystal_growth", 16, p, Vector2.ONE * s * 0.48, false, true)
		crystal.offset = Vector2(0, -25)
		crystal.flip_h = rng.randf() < 0.5
		crystal.modulate = Color(0.85, 0.95, 1.0, 0.92)
		crystals.append({"node": crystal, "point": p, "size": s, "age": 0.0})

func _process(delta: float) -> void:
	if not active:
		return
	age += delta
	var fade: float = _ground_fade()
	ground.modulate.a = fade * 0.92
	for i in range(shards.size() - 1, -1, -1):
		var part: Dictionary = shards[i]
		part.t = float(part.t) + delta
		if float(part.t) >= float(part.life):
			shards.remove_at(i)
	queue_redraw()
	for i in range(crystals.size() - 1, -1, -1):
		var c: Dictionary = crystals[i]
		c.age = float(c.age) + delta
		var node: Sprite2D = c.node
		if float(c.age) >= 0.58:
			node.set("playing", false)
			node.frame = 13
			node.show()
		if float(c.age) >= 0.72:
			node.modulate.a = 0.92 * (1.0 - smoothstep(0.72, 1.08, float(c.age)))
		if float(c.age) >= 0.82 and not c.get("chipped", false):
			c["chipped"] = true
			_scatter(c.point, float(c.size) * 0.65, 3 if reduced else 5)
		if float(c.age) >= 1.08:
			_scatter(c.point, float(c.size), 6 if reduced else 12)
			_burst("crystal_break", 16, c.point, Vector2.ONE * float(c.size) * 0.48)
			node.queue_free()
			crystals.remove_at(i)
	for i in range(effects.size() - 1, -1, -1):
		var e: Dictionary = effects[i]
		e.left = float(e.left) - delta
		if float(e.left) <= 0.0:
			e.node.queue_free()
			effects.remove_at(i)
	if rain_end >= 0.0 and age >= rain_end + 1.45 and effects.is_empty() and crystals.is_empty() and shards.is_empty():
		reset()

func _scatter(p: Vector2, strength: float, count: int) -> void:
	for i in range(count):
		if shards.size() >= (100 if reduced else 240):
			break
		var a: float = rng.randf_range(0.0, TAU)
		var v: Vector2 = Vector2(cos(a), sin(a) * 0.65) * rng.randf_range(25.0, 85.0) * strength
		shards.append({"p": p, "v": v, "t": 0.0, "life": rng.randf_range(0.22, 0.48), "h": rng.randf_range(7.0, 22.0), "size": rng.randf_range(1.5, 4.0)})

func _draw() -> void:
	if not active:
		return
	var fade: float = _ground_fade()
	# Soft local frost illumination, not a screen-wide light.
	for i in range(2 if reduced else 4):
		var r: float = radius * (0.35 + float(i) * 0.16)
		draw_circle(Vector2.ZERO, r, Color(0.35, 0.72, 0.95, 0.006 * fade))
	# Broken wind ribbons with tapered ends and irregular radial motion.
	var peak: float = smoothstep(0.15, 0.65, age) * (1.0 - smoothstep(1.55, 2.7, age))
	var ribbons: int = 4 if reduced else 9
	for k in range(ribbons):
		var a: float = age * (1.35 + float(k % 3) * 0.22) + float(k) * TAU / float(ribbons)
		var segments: int = 7 if reduced else 12
		for j in range(segments):
			var u: float = float(j) / float(segments)
			var b: float = a + u * 0.85
			var c: float = b + 0.85 / float(segments)
			var rr: float = radius * (0.78 + 0.12 * sin(b * 3.0 + age * 2.0 + float(k)) + 0.08 * u)
			var rr2: float = radius * (0.78 + 0.12 * sin(c * 3.0 + age * 2.0 + float(k)) + 0.08 * float(j + 1) / float(segments))
			var p1: Vector2 = Vector2(cos(b), sin(b) * 0.82) * rr
			var p2: Vector2 = Vector2(cos(c), sin(c) * 0.82) * rr2
			var opacity: float = sin((u + 0.04) * PI) * peak
			draw_line(p1.round(), p2.round(), Color(0.47, 0.78, 0.96, opacity * 0.18), 3.0)
			draw_line(p1.round(), p2.round(), Color(0.88, 0.97, 1.0, opacity * 0.78), 1.0)
	# Drifting frost wisps and suspended snow, without rectangular sprites.
	for m in motes:
		var a: float = float(m.angle) + age * float(m.speed)
		var p: Vector2 = Vector2(cos(a), sin(a) * 0.85) * radius * float(m.r)
		var pulse: float = 0.5 + 0.5 * sin(age * 3.0 + float(m.phase))
		var sz: float = float(m.size)
		if sz > 2.0:
			for j in range(3 if reduced else 5):
				var offset: Vector2 = Vector2(float(j - 2) * 4.0, sin(float(j) + a) * 3.0)
				draw_set_transform((p + offset).round(), a, Vector2(1.5, 0.65))
				draw_circle(Vector2.ZERO, sz * (1.6 + pulse), Color(0.77, 0.91, 1.0, 0.025 * fade * pulse))
				draw_set_transform(Vector2.ZERO)
		else:
			var snow: Vector2 = (p + Vector2(sin(a * 2.0) * 5.0, -pulse * 19.0)).round()
			draw_rect(Rect2(snow, Vector2.ONE * (1.0 if sz < 1.5 else 2.0)), Color(0.89, 0.98, 1.0, fade * pulse * 0.9))
	for part in shards:
		var t: float = float(part.t)
		var u: float = clampf(t / float(part.life), 0.0, 1.0)
		var p: Vector2 = part.p + part.v * t - Vector2(0.0, sin(u * PI) * float(part.h))
		var sz: float = float(part.size)
		var alpha: float = 1.0 - u
		draw_colored_polygon(PackedVector2Array([p + Vector2(0,-sz), p + Vector2(sz,0), p + Vector2(0,sz), p + Vector2(-sz,0)]), Color(0.35,0.69,0.88,alpha))
		draw_line(p + Vector2(-sz,0), p + Vector2(0,-sz), Color(0.90,0.99,1.0,alpha), 1.0)
