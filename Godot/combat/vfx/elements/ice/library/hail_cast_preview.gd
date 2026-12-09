extends Node2D
const Cast = preload("res://combat/vfx/elements/ice/hail_cast_visual.gd")
var effect
var flash: float = 0.0
var target: Vector2 = Vector2(440, 220)
var caster: Vector2 = Vector2(180, 300)

func _ready() -> void:
	effect = Cast.new()
	add_child(effect)
	effect.storm_ready.connect(_on_storm)
	_restart()

func _restart() -> void:
	effect.begin(caster, target)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_restart()

func _on_storm(_point: Vector2) -> void:
	flash = 0.4

func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("344738"))
	for x in range(0, 960, 32):
		for y in range(0, 540, 32):
			draw_rect(Rect2(x, y, 32, 32), Color(0.1, 0.2, 0.1, 0.25), false)
	draw_circle(caster, 12, Color("536a99"))
	draw_arc(target, 80, 0, TAU, 64, Color(0.6, 0.85, 1.0, 0.5), 1.0)
	if flash > 0.0:
		draw_circle(target, 80, Color(0.6, 0.85, 1.0, flash * 0.4))
