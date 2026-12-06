extends Node2D
const LIBRARY = preload("res://combat/vfx/elements/water/water_library.gd")
var age := 2.5
func _process(delta: float) -> void:
	age += delta
	if age < 2.5: return
	age = 0.0
	var v := get_viewport_rect().size
	LIBRARY.field(self,"wave",v*Vector2(0.1,0.22),Vector2.RIGHT,v.x*0.28,48,1.1)
	LIBRARY.field(self,"stream",v*Vector2(0.55,0.22),Vector2.RIGHT,v.x*0.28,64,1.6)
	LIBRARY.field(self,"vortex",v*Vector2(0.25,0.65),Vector2.RIGHT,0,56,1.8)
	LIBRARY.field(self,"area",v*Vector2(0.75,0.65),Vector2.RIGHT,0,56,1.1)
