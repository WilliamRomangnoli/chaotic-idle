extends Node2D
const ATLAS = preload("res://combat/vfx/elements/water/water_atlas.gd")
var kind := "wave"
var heading := Vector2.RIGHT
var distance := 180.0
var radius := 55.0
var duration := 0.85
var age := 0.0
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _process(delta: float) -> void:
	age += delta
	if age >= duration:
		queue_free()
		return
	queue_redraw()
func _draw() -> void:
	var u := clampf(age / maxf(duration, 0.01), 0.0, 1.0)
	var fade := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.78, 1.0, u))
	var tint := Color(1,1,1,fade)
	match kind:
		"wave":
			var p := heading * distance * u
			draw_set_transform(p + Vector2(0,-12), heading.angle())
			ATLAS.paint(self,"wave",Vector2.ZERO,Vector2(86,69),u,tint)
		"stream":
			draw_set_transform(Vector2.ZERO,heading.angle())
			var length := distance * smoothstep(0.0,0.25,u)
			ATLAS.paint(self,"stream",Vector2(length*0.5,-12),Vector2(maxf(1.0,length),radius),ATLAS.phase_at("stream",age),tint)
		"vortex":
			ATLAS.paint(self,"ripple",Vector2.ZERO,Vector2(radius*2,radius),fmod(u*2.0,1.0),tint)
			ATLAS.paint(self,"vortex",Vector2(0,-radius*0.35),Vector2.ONE*radius*2,ATLAS.phase_at("vortex",age),tint)
		"area":
			ATLAS.paint(self,"ripple",Vector2.ZERO,Vector2(radius*2,radius),u,tint)
			ATLAS.paint(self,"splash",Vector2(0,-radius*0.35),Vector2(radius*2,radius*1.6),u,tint)
	draw_set_transform(Vector2.ZERO)
