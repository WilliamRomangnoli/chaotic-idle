extends Node2D
var props: Array = []
var special: Array = []
var t: float = 0.0
var tick: float = 0.0
func _ready() -> void:
	t = fposmod(position.x * 0.017 + position.y * 0.013, 20.0)
	for obj in props:
		var k := str(obj.name)
		if k.begins_with("arvore_lanternas") or k.begins_with("arvore_espiral") or k.begins_with("cristal_") or k.begins_with("dente_de_leao") or k.begins_with("cachoeira_"):
			special.append(obj)
func _process(delta: float) -> void:
	t += delta
	tick += delta
	if tick >= 0.05:
		tick = 0.0
		queue_redraw()
func _draw() -> void:
	for i in range(18):
		var f := float(i)
		var p := Vector2(fposmod(f*83.7+t*(3.0+fmod(f,3.0)),512.0),fposmod(f*137.1-t*5.0+sin(t+f)*9.0,512.0)).floor()
		var a := 0.20+0.25*(0.5+0.5*sin(t*1.4+f))
		draw_rect(Rect2(p,Vector2(2,2)),Color(1.0,0.91,0.55,a))
		if i < 3:
			draw_set_transform(p,sin(t+f)*0.8,Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([Vector2(-3,0),Vector2(0,-2),Vector2(4,0),Vector2(0,2)]),Color(0.62,0.73,0.29,0.55))
			draw_set_transform(Vector2.ZERO)
	var x := 170.0+sin(t*0.15)*12.0
	for i in range(8):
		var w := 8.0+float(i)*5.0
		draw_colored_polygon(PackedVector2Array([Vector2(x-w,20),Vector2(x+w,20),Vector2(x-85+w*2,310),Vector2(x-85-w*2,310)]),Color(1.0,0.94,0.65,0.014))

	for obj in special:
		var k := str(obj.name)
		var p := Vector2(float(obj.x), float(obj.y)) - position
		var phase := t + p.x * 0.03 + p.y * 0.02
		if k.begins_with("cachoeira_"):
			continue
		elif k.begins_with("dente_de_leao"):
			for j in range(3):
				var u := fposmod(phase*0.18+float(j)/3.0,1.0)
				var seed := p+Vector2(u*46.0,-18.0-u*38.0+sin(phase+j)*4.0)
				draw_line(seed,seed+Vector2(-2,4),Color(0.95,0.91,0.7,0.5*sin(u*PI)),1.0)
				draw_circle(seed,1.5,Color(1.0,0.98,0.85,0.65*sin(u*PI)))
		else:
			var tint := Color(1.0,0.77,0.28,1.0) if k.begins_with("arvore_lanternas") else Color(0.42,0.85,1.0,1.0)
			if k.begins_with("arvore_espiral"): tint = Color(0.65,1.0,0.48,1.0)
			for j in range(5):
				var a := phase*0.45+float(j)*TAU/5.0
				var mote := p+Vector2(cos(a)*24.0,-24.0+sin(a*1.3)*15.0)
				var opacity := 0.35+0.25*sin(phase*2.0+j)
				draw_circle(mote,4.0,Color(tint.r,tint.g,tint.b,opacity*0.12))
				draw_circle(mote,1.5,Color(tint.r,tint.g,tint.b,opacity))
