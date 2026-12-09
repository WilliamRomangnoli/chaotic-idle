extends Node2D
const VISUAL = preload("res://combat/vfx/elements/water/tsunami_visual.gd")
var wave: Node2D
var elapsed := 0.0
func _ready() -> void:
	wave = VISUAL.new()
	add_child(wave)
func _process(delta: float) -> void:
	elapsed += delta
	var viewport_size := get_viewport_rect().size
	wave.position = Vector2(lerpf(viewport_size.x*0.2,viewport_size.x*0.8,fmod(elapsed,3.0)/3.0),viewport_size.y*0.6)
func _draw() -> void:
	for x in range(0,2000,32):
		for y in range(0,1200,32):
			var c := Color(0.20,0.29,0.19) if (floori(x/32.0)+floori(y/32.0))%2 == 0 else Color(0.23,0.32,0.21)
			draw_rect(Rect2(x,y,32,32),c)
