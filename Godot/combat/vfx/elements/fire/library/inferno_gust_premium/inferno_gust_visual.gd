extends Node2D
const FLAME = preload("res://combat/vfx/elements/fire/library/inferno_gust_premium/flame_wind.png")
const SMOKE = preload("res://combat/vfx/elements/fire/library/inferno_gust_premium/embers_smoke.png")
const ARC = preload("res://combat/vfx/elements/fire/library/inferno_gust_premium/wind_arc.png")
var heading := Vector2.RIGHT
var reach := 220.0
var age := 0.0
var duration := 0.65
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func update_effect(time: float) -> void:
	age = time
	queue_redraw()
func _draw() -> void:
	var t := clampf(age / duration, 0.0, 1.0)
	var fade := 1.0 - smoothstep(duration, duration + 0.30, age)
	var grow := smoothstep(0.0, 0.18, age)
	var length := maxf(4.0, reach * t)
	var angle := heading.angle()
	draw_set_transform(Vector2.ZERO, angle)
	# Ground contact and low smoke are drawn behind the flame.
	for i in range(5):
		var f := float(i + 1) / 5.0
		draw_set_transform(Vector2(length*f, 0).rotated(angle), angle, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, (10.0+24.0*f)*grow, Color(0.09,0.05,0.03,0.12*fade))
	draw_set_transform(Vector2(0,-23), angle)
	var width := (24.0 + 75.0*t)*grow
	# Reference flame points left; mirror so its narrow origin stays at the caster.
	draw_set_transform(Vector2(length,0).rotated(angle)+Vector2(0,-23), angle, Vector2(-1,1))
	draw_texture_rect(FLAME, Rect2(0,-width*0.5,length,width), false, Color(1,1,1,fade*grow))
	draw_set_transform(Vector2(0,-23), angle)
	for i in range(4):
		var f := fposmod(t*1.6+float(i)/4.0,1.0)
		var x := f*length
		var r := (12.0+28.0*f)*grow
		var opacity := sin(f*PI)*fade*grow
		draw_texture_rect(ARC, Rect2(x-r*0.5,-r,r,r*2.0),false,Color(1,1,1,opacity*0.72))
	if age > duration*0.45:
		draw_texture_rect(SMOKE,Rect2(length*0.65,-width*0.4,length*0.35,width*0.8),false,Color(1,1,1,fade*0.7))
	for i in range(28):
		var f := fposmod(float(i)*0.618+age*1.7,1.0)
		var x := f*length
		var y := sin(float(i)*2.39+age*13.0)*width*0.47*f
		var a := sin(f*PI)*fade*grow
		var c := Color(1.0,0.55+0.35*f,0.12,a)
		draw_rect(Rect2(Vector2(x,y),Vector2(2.0+f,2.0)),c)
	draw_set_transform(Vector2.ZERO)
