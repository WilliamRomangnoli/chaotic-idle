extends Node2D
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const VFX = preload("res://combat/effects/elemental_vfx.gd")
var direction := Vector2.RIGHT
var travel_range := 350.0
var speed := 700.0
var target: Node2D
var complete := false
var age := 0.0
var ending := -1.0
var timer := 0.0
var head: Node2D
var sprite: Sprite2D
func _ready() -> void:
	head = Node2D.new()
	head.position = direction * PARAMS.PROJECTILE_OFFSET
	add_child(head)
	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/attacks/fearocity_vfx.png")
	sprite.hframes = 8
	sprite.vframes = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position.y = -25.0
	head.add_child(sprite)
	VFX.burst(head, Vector2.UP, 12, 0.3, Color(1,0.55,0.12,0.9), Vector2(20,65), Vector2(1,3), 150, Vector2(0,-30), true)
func _process(delta: float) -> void:
	age += delta
	if ending >= 0.0:
		ending += delta
		sprite.frame = mini(15, 10 + int(ending * 24.0))
		sprite.modulate.a = clampf(1.0-ending/0.36,0.0,1.0)
		if ending >= 0.75: complete = true
	elif age < PARAMS.PROJECTILE_DELAY:
		sprite.frame = mini(5,int(age*24.0))
	else:
		var d := minf(travel_range,(age-PARAMS.PROJECTILE_DELAY)*speed)
		var previous := head.global_position
		head.position = direction*(PARAMS.PROJECTILE_OFFSET+d)
		sprite.frame = 6 + int(age*24.0)%4
		timer += delta
		if timer >= 0.065:
			timer = 0.0
			var dust := VFX.burst(self,-direction,6,0.38,Color(0.48,0.35,0.25,0.55),Vector2(15,70),Vector2(2,5),100,Vector2.ZERO)
			dust.position = head.position
			var sparks := VFX.burst(self,-direction,5,0.30,Color(1,0.55,0.12,0.9),Vector2(25,90),Vector2(1,2),75,Vector2(0,-65),true)
			sparks.position = head.position + Vector2(0,-20)
		if d >= travel_range or (is_instance_valid(target) and Geometry2D.get_closest_point_to_segment(target.global_position,previous,head.global_position).distance_to(target.global_position) <= PARAMS.PROJECTILE_HIT_RADIUS):
			ending = 0.0
			VFX.burst(head,Vector2.UP,24,0.45,Color(1,0.45,0.08,0.9),Vector2(45,135),Vector2(1,3),180,Vector2(0,-35),true)
			VFX.burst(head,Vector2.UP,20,0.65,Color(0.5,0.4,0.32,0.65),Vector2(25,95),Vector2(2,6),180,Vector2.ZERO)
	queue_redraw()
func _draw() -> void:
	if not is_instance_valid(head): return
	if ending >= 0.0:
		var u := clampf(ending/0.45,0.0,1.0)
		draw_set_transform(head.position,0.0,Vector2(1,0.55))
		draw_arc(Vector2.ZERO,12+48*u,0,TAU,40,Color(1,0.55,0.15,0.85*(1-u)),2.5,true)
		return
	var strength := clampf(age/PARAMS.PROJECTILE_DELAY,0.0,1.0)
	for i in range(3):
		var phase := age*13.0+float(i)*TAU/3.0
		var center := head.position+Vector2(0,-10.0-float(i)*15.0)
		var radius := (13.0+float(i)*7.0)*strength
		if radius < 1.0: continue
		var points := PackedVector2Array()
		for j in range(15):
			var a := phase+float(j)*0.12
			points.append(center+Vector2(cos(a)*radius,sin(a)*radius*0.45))
		draw_polyline(points,Color(0.68,0.83,1.0,0.65*strength),1.5,true)
		var rock := center+Vector2(cos(phase+2.0)*radius,sin(phase+2.0)*radius*0.45)
		draw_circle(rock,2.2,Color(0.43,0.32,0.25,0.9))
