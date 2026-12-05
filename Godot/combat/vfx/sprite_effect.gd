extends Node2D
const PROJECTION = preload("res://combat/vfx/perspective.gd")
var base_offset := Vector2.ZERO
var height_peak := 0.0
var shadow_radius := 0.0
var current_height := 0.0
var sprite: Sprite2D
var duration: float = 1.0
var elapsed: float = 0.0
var frames: int = 1
var velocity := Vector2.ZERO
func _process(delta: float) -> void:
	elapsed += delta
	position += velocity * delta
	current_height = PROJECTION.arc_height(elapsed / duration, height_peak)
	sprite.position = base_offset + PROJECTION.lift(current_height)
	if shadow_radius > 0.0:
		queue_redraw()
	sprite.frame = clampi(int(elapsed / duration * frames), 0, frames - 1)
	if elapsed >= duration:
		queue_free()

func _draw() -> void:
	if shadow_radius <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, PROJECTION.shadow_scale(current_height))
	for i in range(4):
		draw_circle(Vector2.ZERO, shadow_radius * (1.0 - float(i) * 0.17), Color(0.04, 0.03, 0.02, 0.12 / (1.0 + current_height / 80.0)))
	draw_set_transform(Vector2.ZERO)
