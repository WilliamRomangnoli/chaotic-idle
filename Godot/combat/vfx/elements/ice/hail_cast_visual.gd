extends Node2D
signal storm_ready(target: Vector2)
signal finished
const Atlas = preload("res://combat/vfx/elements/ice/ice_animation.gd")
var age: float = 0.0
var target_point: Vector2
var circle
var spirals: Array[Sprite2D] = []
var active: bool = false
var emitted: bool = false
var cast_time: float = 0.65
var reduced: bool = false
var spiral_scales: Array[Vector2] = []

func begin(caster: Vector2, target: Vector2, radius: float = 80.0, delay: float = 0.65, low_quality: bool = false) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	spirals.clear()
	spiral_scales.clear()
	cast_time = maxf(0.05, delay)
	reduced = low_quality
	age = 0.0
	emitted = false
	active = true
	target_point = target
	circle = Atlas.new()
	add_child(circle)
	circle.global_position = caster
	circle.scale = Vector2(0.8, 0.48)
	circle.play_sheet("cast_circle", 16, true)
	var total: int = 3 if reduced else 5
	for i in range(total):
		var angle: float = TAU * float(i) / float(total)
		var s = Atlas.new()
		add_child(s)
		s.global_position = target + Vector2(cos(angle), sin(angle)) * radius * 0.72
		var size: float = 0.42 + 0.05 * float(i % 3)
		s.scale = Vector2(size, size * 0.8)
		spiral_scales.append(s.scale)
		s.flip_h = i % 2 == 1
		s.play_sheet("frost_spiral", 16, true)
		s.modulate.a = 0.0
		spirals.append(s)

func _process(delta: float) -> void:
	if not active:
		return
	age += delta
	var u: float = clampf(age / cast_time, 0.0, 1.0)
	circle.scale = Vector2(0.8, 0.48) * lerpf(0.55, 1.0, smoothstep(0.0, 0.65, u))
	circle.modulate.a = smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(cast_time, cast_time + 0.25, age))
	for i in range(spirals.size()):
		var s: Sprite2D = spirals[i]
		var local_age: float = age - cast_time * (0.12 + float(i) * 0.07)
		var grow: float = smoothstep(0.0, maxf(0.05, cast_time * 0.35), local_age)
		s.scale = spiral_scales[i] * lerpf(0.55, 1.0, grow)
		s.modulate.a = grow * (1.0 - smoothstep(cast_time, cast_time + 0.4, age))
	if age >= cast_time and not emitted:
		emitted = true
		storm_ready.emit(target_point)
	if age >= cast_time + 0.4:
		active = false
		for child in get_children():
			child.queue_free()
		spirals.clear()
		finished.emit()
