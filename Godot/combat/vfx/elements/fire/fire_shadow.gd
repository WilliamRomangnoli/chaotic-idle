extends Node2D
# Cosmetic ground shadow, independent of the elevated projectile draw order.
var height_px := 20.0
var phase := 0.0
func _ready() -> void:
	visible = false
func update_shadow(h: float, t: float) -> void:
	height_px = h
	phase = t
	visible = true
	queue_redraw()
func _draw() -> void:
	var spread := 1.0 + height_px / 160.0
	var opacity := clampf(0.49 - height_px * 0.004, 0.20, 0.49)
	for layer in range(3):
		var radius := (17.0 - float(layer)*3.0) * spread
		var points := PackedVector2Array()
		for i in range(24):
			var a := TAU * float(i) / 24.0
			points.append(Vector2(cos(a)*radius, sin(a)*radius*0.42))
		draw_colored_polygon(points, Color(0.07,0.045,0.025,opacity * (0.22 + float(layer)*0.12)))
	var glow := PackedVector2Array()
	for i in range(24):
		var a := TAU * float(i) / 24.0
		glow.append(Vector2(cos(a)*23.0,sin(a)*10.0))
	draw_colored_polygon(glow, Color(1.0,0.35,0.06,0.039 + 0.011*sin(phase*19.0)))
