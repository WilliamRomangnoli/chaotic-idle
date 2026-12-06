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

func begin(caster: Vector2, target: Vector2, radius: float = 80.0) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	spirals.clear()
	age = 0.0
	emitted = false
	active = true
	target_point = target
	circle = Atlas.new()
	add_child(circle)
	circle.global_position = caster
	circle.scale = Vector2(0.8, 0.48)
	circle.play_sheet("cast_circle", 16, true)
	for i in range(5):
		var angle: float = TAU * float(i) / 5.0
		var s = Atlas.new()
		add_child(s)
		s.global_position = target + Vector2(cos(angle), sin(angle)) * radius * 0.72
		s.scale = Vector2(0.52, 0.42)
		s.play_sheet("frost_spiral", 16, true)
		s.modulate.a = 0.0
		spirals.append(s)

func _process(delta: float) -> void:
	if not active:
		return
	age += delta
	circle.modulate.a = clampf(minf(age / 0.12, (0.75 - age) / 0.20), 0.0, 1.0)
	for i in range(spirals.size()):
		var s: Sprite2D = spirals[i]
		var local_age: float = age - 0.10 - float(i) * 0.045
		s.modulate.a = clampf(minf(local_age / 0.22, (1.05 - age) / 0.40), 0.0, 1.0)
	if age >= 0.65 and not emitted:
		emitted = true
		storm_ready.emit(target_point)
	if age >= 1.05:
		active = false
		for child in get_children():
			child.queue_free()
		spirals.clear()
		finished.emit()
