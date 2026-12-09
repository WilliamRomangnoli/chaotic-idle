extends Node2D
const Cast = preload("res://combat/vfx/elements/ice/hail_cast_visual.gd")
const Rain = preload("res://combat/vfx/elements/ice/hail_rain_visual.gd")
var cast_effect
var rain_effect
var caster := Vector2(180, 300)
var target := Vector2(440, 240)
var reduced: bool = false
const Impact = preload("res://combat/vfx/elements/ice/hail_impact_visual.gd")
var impact_effect
func _ready() -> void:
	cast_effect = Cast.new()
	rain_effect = Rain.new()
	impact_effect = Impact.new()
	add_child(impact_effect)
	add_child(cast_effect)
	add_child(rain_effect)
	cast_effect.storm_ready.connect(_storm)
	rain_effect.fragment_landed.connect(_landed)
	_restart()
func _restart() -> void:
	rain_effect.active = false
	rain_effect.queue_redraw()
	impact_effect.reset()
	cast_effect.begin(caster, target, 80.0)
func _storm(point: Vector2) -> void:
	impact_effect.begin(point, 80.0, reduced)
	rain_effect.begin(point, 80.0, 42, reduced)
func _landed(point: Vector2, strength: float) -> void:
	impact_effect.land(point, strength)
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			reduced = not reduced
			_restart()
		elif event.keycode == KEY_SPACE:
			_restart()
func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("344738"))
	for x in range(0, 960, 32):
		for y in range(0, 540, 32):
			draw_rect(Rect2(x, y, 32, 32), Color(0.1, 0.2, 0.1, 0.25), false)
	draw_circle(caster, 12, Color("536a99"))
	draw_arc(target, 80, 0, TAU, 64, Color(0.6, 0.85, 1.0, 0.5), 1.0)
