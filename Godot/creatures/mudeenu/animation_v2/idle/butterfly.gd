extends Node2D
var origin: Vector2
var time: float
var tint: Color
func _ready() -> void:
	origin = position
	time = fmod(position.x * 0.13 + position.y * 0.17, TAU)
	var palette := [Color("#e9a83f"), Color("#6cb8e5"), Color("#d68edc"), Color("#f1d77c")]
	tint = palette[int(time * 3.0) % palette.size()]
func _process(delta: float) -> void:
	time += delta
	position = origin + Vector2(sin(time * 0.65) * 65.0 + sin(time * 0.23) * 18.0, cos(time * 0.9) * 30.0 + sin(time * 2.1) * 8.0)
	queue_redraw()
func _draw() -> void:
	var flap := 0.25 + absf(sin(time * 17.0)) * 0.75
	draw_ellipse_shadow()
	for side in [-1.0, 1.0]:
		var s := float(side) * flap
		var wing := PackedVector2Array([Vector2(0,0),Vector2(s*3,-5),Vector2(s*8,-7),Vector2(s*10,-4),Vector2(s*9,0),Vector2(s*5,2),Vector2(s*7,5),Vector2(s*3,6)])
		draw_colored_polygon(wing, Color(0.16,0.11,0.09))
		draw_colored_polygon(PackedVector2Array([Vector2(s*2,0),Vector2(s*4,-4),Vector2(s*8,-5),Vector2(s*8,-1),Vector2(s*4,1)]), tint)
		draw_colored_polygon(PackedVector2Array([Vector2(s*2,2),Vector2(s*5,2),Vector2(s*5,4),Vector2(s*3,4)]), tint.darkened(0.2))
		draw_rect(Rect2(Vector2(s*6,-3),Vector2(1,1)), Color(1,0.95,0.7))
	draw_line(Vector2(0,-4), Vector2(0,4), Color(0.12,0.1,0.08), 2.0)
func draw_ellipse_shadow() -> void:
	draw_set_transform(Vector2(0,20),0.0,Vector2(1.0,0.35))
	draw_circle(Vector2.ZERO,5.0,Color(0.05,0.08,0.04,0.2))
	draw_set_transform(Vector2.ZERO)
