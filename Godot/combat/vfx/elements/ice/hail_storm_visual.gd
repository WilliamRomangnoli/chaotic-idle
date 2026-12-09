extends Node2D
## Visual only. Existing attack executor owns all damage.
const Cast = preload("res://combat/vfx/elements/ice/hail_cast_visual.gd")
const Rain = preload("res://combat/vfx/elements/ice/hail_rain_visual.gd")
const Impact = preload("res://combat/vfx/elements/ice/hail_impact_visual.gd")
var cast_fx: Node2D
var rain_fx: Node2D
var impact_fx: Node2D
var complete: bool = false
var age: float = 0.0
var delay: float = 0.65
var started: bool = false
var center: Vector2
var radius: float
var reduced: bool

func begin(origin: Vector2, point: Vector2, area_radius: float, cast_delay: float) -> void:
	center = point
	radius = area_radius
	delay = maxf(0.0, cast_delay)
	reduced = OS.has_feature("web") or OS.has_feature("mobile")
	impact_fx = Impact.new()
	cast_fx = Cast.new()
	rain_fx = Rain.new()
	add_child(impact_fx)
	add_child(cast_fx)
	add_child(rain_fx)
	impact_fx.z_index = 0
	cast_fx.z_index = 1
	rain_fx.z_index = 2
	rain_fx.fragment_landed.connect(_landed)
	rain_fx.finished.connect(_rain_finished)
	cast_fx.begin(origin, point, radius, delay, reduced)

func _process(delta: float) -> void:
	if complete:
		return
	age += delta
	# Start falling before the authoritative damage deadline, not after it.
	if not started and age >= maxf(0.0, delay - 0.30):
		started = true
		impact_fx.begin(center, radius, reduced)
		rain_fx.begin(center, radius, 42, reduced)
	if started and not rain_fx.active and not impact_fx.active and not cast_fx.active:
		complete = true
	if age > delay + 5.0:
		impact_fx.reset()
		rain_fx.queue_free()
		cast_fx.queue_free()
		complete = true

func _landed(point: Vector2, strength: float) -> void:
	impact_fx.land(point, strength)

func _rain_finished() -> void:
	impact_fx.end_rain()
