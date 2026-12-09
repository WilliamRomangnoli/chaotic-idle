extends Node2D
var t: float = 0.0
var tick: float = 0.0
func _ready() -> void:
	t = fposmod(position.x * 0.017 + position.y * 0.013, 20.0)
func _process(delta: float) -> void:
	t += delta
	tick += delta
	if tick >= 0.05:
		tick = 0.0
		queue_redraw()
func _draw() -> void:
	for i in range(12):
		var f := float(i)
		var p := Vector2(fposmod(f*83.7+t*(3.0+fmod(f,3.0)),512.0),fposmod(f*137.1-t*5.0+sin(t+f)*9.0,512.0)).floor()
		var a := 0.12+0.16*(0.5+0.5*sin(t*1.4+f))
		draw_rect(Rect2(p,Vector2(2,2)),Color(1.0,0.91,0.55,a))
		if i < 3:
			draw_set_transform(p,sin(t+f)*0.8,Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([Vector2(-3,0),Vector2(0,-2),Vector2(4,0),Vector2(0,2)]),Color(0.62,0.73,0.29,0.55))
			draw_set_transform(Vector2.ZERO)
	var x := 170.0+sin(t*0.15)*12.0
	for i in range(8):
		var w := 8.0+float(i)*5.0
		draw_colored_polygon(PackedVector2Array([Vector2(x-w,20),Vector2(x+w,20),Vector2(x-85+w*2,310),Vector2(x-85-w*2,310)]),Color(1.0,0.94,0.65,0.006))
