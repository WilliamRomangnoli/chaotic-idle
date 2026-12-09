extends Node2D
# Deterministic visual state: reconstructs debris after chunk reload.
var phase: float = 0.0
var width: float = 100.0
var heading: Vector2 = Vector2.RIGHT
var seed_id: int = 0
var source: Texture2D
func update_break(p: float, w: float, d: Vector2, ident: int, tex: Texture2D) -> void:
	phase = p
	width = w
	heading = d
	seed_id = ident
	source = tex
	queue_redraw()

func _draw() -> void:
	if source == null: return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id + 713
	if phase < 0.18:
		var h := width * 0.65
		var points := PackedVector2Array([Vector2(-width*0.14,-h),Vector2(-width*0.04,-h*0.8),Vector2(-width*0.12,-h*0.6),Vector2(width*0.05,-h*0.4),Vector2(0,-h*0.2)])
		draw_polyline(points,Color(0.19,0.13,0.09,0.9),2.0,false)
		return
	var t := clampf((phase-0.18)/0.82,0.0,1.0)
	var tex_size := source.get_size()
	for i in range(12):
		var angle := rng.randf_range(0.0,TAU)
		var spread := Vector2.from_angle(angle)*Vector2(1.0,0.55)
		var landing := spread*width*rng.randf_range(0.12,0.39)+heading*width*0.12
		var size := width*rng.randf_range(0.09,0.19)
		var travel := 1.0-pow(1.0-t,2.0)
		var pos := landing*travel
		var lift := sin(t*PI)*width*rng.randf_range(0.13,0.38)
		draw_set_transform(pos,0.0,Vector2(1.0,0.48))
		draw_circle(Vector2.ZERO,size*0.48,Color(0.12,0.10,0.07,0.25))
		draw_set_transform(pos-Vector2(0,lift+size*0.24),angle*0.22*t)
		var region := Rect2(tex_size*Vector2(rng.randf_range(0.34,0.53),rng.randf_range(0.32,0.53)),tex_size*0.16)
		draw_texture_rect_region(source,Rect2(Vector2(-size/2.0,-size/2.0),Vector2(size,size)),region)
	draw_set_transform(Vector2.ZERO)
	if t < 1.0:
		for i in range(15):
			var d := Vector2.from_angle(rng.randf_range(0.0,TAU))*Vector2(1.0,0.48)
			var pos := d*width*(0.12+t*0.5)-Vector2(0,width*0.12*t)
			var radius := width*rng.randf_range(0.035,0.075)*(1.0+t)
			draw_circle(pos,radius,Color(0.67,0.56,0.40,0.32*pow(1.0-t,2.0)))
