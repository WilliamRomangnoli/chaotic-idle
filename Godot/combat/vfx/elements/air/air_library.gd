extends RefCounted
## Factory for cosmetic effects only. No gameplay authority.
const Tornado = preload("res://combat/vfx/elements/air/air_tornado_visual.gd")
const Shape = preload("res://combat/vfx/elements/air/air_shape_visual.gd")
static func spawn(parent: Node2D, origin: Vector2, options: Dictionary = {}) -> Node2D:
	var kind: String = str(options.get("kind","tornado"))
	var effect: Node2D
	if kind in ["tornado","vortex"]:
		var tornado := Tornado.new()
		tornado.fire_enabled = bool(options.get("fire",false))
		tornado.duration = maxf(0.05,float(options.get("duration",2.8)))
		tornado.formation_time = clampf(float(options.get("formation",0.66)),0.01,tornado.duration)
		tornado.visual_scale = maxf(0.1,float(options.get("scale",1.0)))
		tornado.distortion_enabled = bool(options.get("distortion",true))
		tornado.modulate = options.get("tint",Color.WHITE)
		effect = tornado
	else:
		var shape := Shape.new()
		shape.kind = kind
		shape.duration = maxf(0.05,float(options.get("duration",0.8)))
		shape.direction = options.get("direction",Vector2.RIGHT)
		shape.distance = maxf(0.0,float(options.get("distance",120.0)))
		shape.tint = options.get("tint",Color.WHITE)
		effect = shape
	effect.position = origin
	parent.add_child(effect)
	return effect
