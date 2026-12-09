extends Node2D
# Visual only; no collision or gameplay changes.
var water_cells: Array[Vector2] = []
var elapsed: float = 0.0
var frame_time: float = 0.0
func _process(delta: float) -> void:
	elapsed += delta
	frame_time += delta
	if frame_time >= 0.083333:
		frame_time = 0.0
		queue_redraw()
func _draw() -> void:
	for i in range(water_cells.size()):
		var p: Vector2 = water_cells[i]
		var phase: float = elapsed * 1.5 + float(i) * 1.73
		var alpha: float = 0.12 + 0.12 * sin(phase)
		var x: float = floorf(4.0 + 12.0 * (0.5 + 0.5 * sin(phase * 0.7)))
		var y: float = float(5 + (i * 13) % 20)
		draw_rect(Rect2(p + Vector2(x,y),Vector2(8,1)),Color(0.65,0.9,0.94,alpha))
		if i % 3 == 0:
			draw_rect(Rect2(p + Vector2(5,y+3),Vector2(4,1)),Color(0.15,0.4,0.5,alpha))
	for i in range(18):
		var t: float = fposmod(elapsed * 0.65 + float(i)/18.0,1.0)
		var px: float = floorf(480.0 + sin(float(i)*2.4) * (8.0 + 28.0*t))
		var py: float = floorf(181.0 + 20.0*t)
		draw_rect(Rect2(Vector2(px,py),Vector2(3,2)),Color(0.84,0.96,1.0,0.45*(1.0-t)))
