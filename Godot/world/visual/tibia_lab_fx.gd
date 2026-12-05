extends Node2D
const PROJECTION = preload("res://combat/vfx/perspective.gd")
var age := 0.0
func _process(delta: float) -> void:
	age += delta
	if age >= 0.8: queue_free()
	else: queue_redraw()
func _draw() -> void:
	var t := clampf(age/0.8,0.0,1.0)
	for i in range(8):
		var p := Vector2.from_angle(TAU*i/8.0)*t*96.0
		var h := PROJECTION.arc_height(t,32.0)
		draw_set_transform(p,0,Vector2(1,0.4))
		draw_circle(Vector2.ZERO,7,Color(0,0,0,0.3*(1-t)))
		draw_set_transform(Vector2.ZERO)
		draw_circle(p+PROJECTION.lift(h),5*(1-t)+1,Color(1,0.5,0.1,1-t))
