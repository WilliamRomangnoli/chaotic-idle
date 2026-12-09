extends Node2D
var progress := 0.0
var direction := Vector2.RIGHT
func _draw() -> void:
	if progress >= 1.0: return
	for i in range(18):
		var angle := float(i)*2.39996
		var spread := Vector2.from_angle(angle)*(12.0+float(i%5)*7.0)*progress
		var at := direction*progress*36.0+spread+Vector2(0,-sin(progress*PI)*25.0)
		var tint := Color(0.42,0.25,0.12,1.0-progress) if i%3 == 0 else Color(0.48,0.68,0.22,1.0-progress)
		draw_rect(Rect2(at,Vector2(4,3)),tint)
