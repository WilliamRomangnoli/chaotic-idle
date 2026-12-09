extends Node2D
const QUALITY = preload("res://combat/vfx/quality.gd")
## Cosmetic ground decals. Coordinates are local to the battle parent.
const SCORCH = preload("res://combat/vfx/elements/fire/scorch.png")
const CRACKS = [preload("res://combat/vfx/earth/cracks/crack_01.png"), preload("res://combat/vfx/earth/cracks/crack_02.png"), preload("res://combat/vfx/earth/cracks/crack_03.png")]
const RUBBLE = preload("res://combat/vfx/earth/rocks/destroyed/formation_10.png")
var kind: String = "fire"
var variant: int = 0
var age: float = 0.0
var lifetime: float = 2.4
const LIFETIMES = {"fire": 2.4, "earth": 1.8, "water": 1.2, "air": 0.95, "steam": 0.85}
var wind_direction: Vector2 = Vector2.RIGHT
var low_quality: bool = false
var available: bool = false

static func spawn(parent: Node2D, at: Vector2, element: String, direction: Vector2 = Vector2.ZERO, surface: String = "solid") -> void:
	if surface == "blocked":
		return
	if surface == "water":
		element = "steam" if element == "fire" else ("water" if element in ["earth", "air"] else element)
	if not LIFETIMES.has(element) or not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var limit: int = QUALITY.budget(12, 18, 24)
	var count: int = 0
	var reusable: Node2D = null
	for child in parent.get_children():
		if child.is_in_group("temporary_ground_vfx") and not child.is_queued_for_deletion():
			count += 1
			if child.available: reusable = child
	if reusable == null and count >= limit:
		return
	var effect = reusable if reusable != null else load("res://combat/vfx/ground_effects.gd").new()
	effect.available = false
	effect.age = 0.0
	effect.position = at
	effect.kind = element
	effect.variant = posmod(int(at.x + at.y), 3)
	effect.lifetime = float(LIFETIMES[element])
	effect.low_quality = QUALITY.level() == 0
	if direction.length_squared() > 0.001:
		effect.wind_direction = direction.normalized()
	else:
		effect.wind_direction = Vector2.RIGHT.rotated(float(effect.variant) * TAU / 3.0)
	if reusable == null: parent.add_child(effect)
	effect.show()
	effect.set_process(true)
	effect.queue_redraw()
func _ready() -> void:
	add_to_group("temporary_ground_vfx")
	z_as_relative = false
	z_index = -15
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		available = true
		hide()
		set_process(false)
		return
	visible = QUALITY.on_screen(self)
	if visible: queue_redraw()
func _opacity() -> float:
	return clampf(age / 0.08, 0.0, 1.0) * (1.0 - smoothstep(lifetime * 0.58, lifetime, age))
func _draw() -> void:
	var alpha: float = _opacity()
	if kind == "fire":
		draw_texture_rect(SCORCH, Rect2(-20, -12, 40, 24), false, Color(1, 1, 1, alpha))
	elif kind == "earth":
		draw_texture_rect(CRACKS[variant], Rect2(-25, -15, 50, 30), false, Color(1, 1, 1, alpha))
		for i in range(2 if low_quality else 4):
			var angle: float = float(i) * TAU / 4.0 + float(variant)
			var t: float = minf(age, 0.55)
			var offset := Vector2(cos(angle) * t * 30.0, sin(angle) * t * 16.0 - maxf(0.0, 38.0*t - 70.0*t*t))
			draw_texture_rect(RUBBLE, Rect2(offset - Vector2(8, 8), Vector2(16, 16)), false, Color(1, 1, 1, alpha))
	elif kind == "water":
		for i in range(3):
			var t: float = age - float(i) * 0.15
			if t < 0.0 or t > 0.75:
				continue
			var radius: float = 4.0 + t * 32.0
			var points := PackedVector2Array()
			for j in range(33):
				var angle: float = float(j) * TAU / 32.0
				points.append(Vector2(roundf(cos(angle)*radius), roundf(sin(angle)*radius*0.55)))
			draw_polyline(points, Color(0.65, 0.88, 1.0, (1.0-t/0.75)*0.75*alpha), 1.0, false)
		for i in range(4 if low_quality else 8):
			var angle: float = float(i) * TAU / 8.0
			var t: float = age
			if t < 0.45:
				var offset := Vector2(cos(angle)*t*42.0, sin(angle)*t*23.0-maxf(0.0, 55.0*t-125.0*t*t)).round()
				draw_rect(Rect2(offset, Vector2(2, 3)), Color(0.7, 0.9, 1.0, (1.0-t/0.45)*alpha))

	elif kind == "air":
		var progress: float = clampf(age / lifetime, 0.0, 1.0)
		var side := Vector2(-wind_direction.y, wind_direction.x)
		var count: int = 6 if low_quality else 12
		for i in range(count):
			var phase: float = float(i) * TAU / float(count)
			var drift: Vector2 = wind_direction * (progress * 34.0 + cos(phase) * (5.0 + progress * 13.0))
			drift += side * sin(phase + progress * 3.0) * (5.0 + progress * 17.0)
			drift.y *= 0.55
			var size: float = 2.0 + float(i % 3) + progress * 2.0
			draw_rect(Rect2(drift.round(), Vector2(size, maxf(1.0, size * 0.5)).round()), Color(0.70, 0.64, 0.51, alpha * 0.55))
		for i in range(2):
			var points := PackedVector2Array()
			for j in range(9):
				var angle: float = float(j) * 0.22 + progress * 2.0 + float(i) * PI
				var radius: float = 8.0 + progress * 18.0
				var point: Vector2 = wind_direction * (cos(angle) * radius + progress * 24.0) + side * sin(angle) * radius
				point.y *= 0.55
				points.append(point.round())
			draw_polyline(points, Color(0.84, 0.88, 0.79, alpha * 0.6), 1.0, false)

	elif kind == "steam":
		for i in range(4 if low_quality else 8):
			var phase: float = float(i) * TAU / 8.0
			var offset := Vector2(cos(phase) * (4.0 + age * 12.0), sin(phase) * 4.0 - age * 22.0).round()
			var width: float = roundf(4.0 + age * 8.0)
			draw_rect(Rect2(offset, Vector2(width, width * 0.6)), Color(0.83, 0.88, 0.88, alpha * 0.4))

static func clear(parent: Node2D) -> void:
	for child in parent.get_children():
		if child.is_in_group("temporary_ground_vfx"):
			child.hide()
			child.queue_free()
