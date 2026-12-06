extends Node2D
const PROJECTILE = preload("res://combat/vfx/elements/water/water_projectile.gd")
var projectile: Node2D
var age := 0.0
func _ready() -> void:
	projectile = PROJECTILE.new()
	add_child(projectile)
func _process(delta: float) -> void:
	age += delta
	var t := fmod(age,3.0)/3.0
	var view := get_viewport_rect().size
	var direction := Vector2.RIGHT if int(age/3.0)%2 == 0 else Vector2.LEFT
	var x := lerpf(view.x*0.15,view.x*0.85,t if direction.x>0 else 1.0-t)
	projectile.update_pose(Vector2(x,view.y*0.55),direction,t,delta)
	queue_redraw()
func _draw() -> void:
	var view := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,view),Color(0.16,0.23,0.22))
	for x in range(0,int(view.x),32):
		for y in range(0,int(view.y),32):
			draw_rect(Rect2(x,y,31,31),Color(0.23,0.31,0.29) if (int(x/32)+int(y/32))%2==0 else Color(0.21,0.28,0.26))
