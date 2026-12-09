extends Node2D
const Tornado = preload("res://combat/vfx/elements/air/air_tornado_visual.gd")
func _ready() -> void:
	_spawn()
func _spawn() -> void:
	var effect := Tornado.new()
	effect.position = Vector2(480,365)
	add_child(effect)
	await effect.tree_exited
	await get_tree().create_timer(0.45).timeout
	if is_inside_tree():
		_spawn()
func _draw() -> void:
	draw_rect(Rect2(0,0,960,540),Color("354335"))
	for x in range(0,960,48):
		for y in range(0,540,48):
			if int(x/48+y/48) % 2 == 0:
				draw_rect(Rect2(x,y,48,48),Color("3e4b39"))
