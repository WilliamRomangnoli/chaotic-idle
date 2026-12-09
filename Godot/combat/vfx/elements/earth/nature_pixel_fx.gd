extends RefCounted
## Reusable pixel-art nature primitives. Draw only inside a CanvasItem draw callback.
static func mote(canvas: Node2D, p: Vector2, alpha: float, size: float = 2.0) -> void:
	if alpha <= 0.01: return
	var q := p.snapped(Vector2(2,2))
	canvas.draw_rect(Rect2(q-Vector2.ONE*size,Vector2.ONE*size*2.0),Color(0.30,0.55,0.12,alpha*0.55))
	canvas.draw_rect(Rect2(q-Vector2.ONE,Vector2(2,2)),Color(0.86,0.98,0.48,alpha))

static func leaf_fx(canvas: Node2D, p: Vector2, angle: float, alpha: float, size: float) -> void:
	if alpha <= 0.01: return
	var q := p.snapped(Vector2(2,2))
	var u := Vector2.from_angle(angle)*size
	var v := u.orthogonal()*0.45
	canvas.draw_colored_polygon(PackedVector2Array([q-u,q+v,q+u,q-v]),Color(0.15,0.25,0.06,alpha))
	canvas.draw_colored_polygon(PackedVector2Array([q-u*0.7,q+v*0.65,q+u*0.8,q-v*0.45]),Color(0.52,0.73,0.20,alpha))
	canvas.draw_line(q-u*0.6,q+u*0.65,Color(0.78,0.88,0.39,alpha),1.0,false)

