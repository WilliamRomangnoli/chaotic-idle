extends Node2D
var extent := Vector2(24, 9)
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, extent)
	for i in range(5):
		draw_circle(Vector2.ZERO, 1.0 - float(i)*0.14, Color(0.035,0.055,0.025,0.045))
	draw_set_transform(Vector2.ZERO)
