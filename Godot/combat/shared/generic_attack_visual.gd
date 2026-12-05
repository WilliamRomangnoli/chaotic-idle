extends Node2D
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
var card: int
var direction := Vector2.RIGHT
var ground_distance := 0.0
var caster: Node2D
var target: Node2D
var age := 0.0
var sludge_fx: Node2D
var fear_fx: Node2D
const FEAR_VFX = preload("res://combat/effects/fearocity_vfx.gd")
const SLUDGE_VFX = preload("res://combat/effects/sludge_gush_vfx.gd")
func _ready() -> void:
	z_index = 50
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "fearocity":
		fear_fx = FEAR_VFX.new()
		fear_fx.direction = direction.normalized()
		fear_fx.travel_range = PARAMS.projectile_range(card)
		fear_fx.speed = PARAMS.projectile_speed(card)
		fear_fx.target = target
		add_child(fear_fx)
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "sludge_gush":
		sludge_fx = SLUDGE_VFX.new()
		sludge_fx.direction = direction.normalized()
		sludge_fx.travel_range = PARAMS.projectile_range(card)
		sludge_fx.speed = PARAMS.projectile_speed(card)
		sludge_fx.target = target
		add_child(sludge_fx)
func _process(delta: float) -> void:
	if is_instance_valid(fear_fx):
		if fear_fx.complete: queue_free()
		return
	if is_instance_valid(sludge_fx):
		if sludge_fx.complete: queue_free()
		return
	age += delta
	var kind := PARAMS.kind(card)
	var duration := 0.65
	if kind == "area": duration = float(PARAMS.execution(card).get("delay",0.65))+0.25
	elif kind in ["homing","projectile"]: duration = 0.25+PARAMS.projectile_range(card)/PARAMS.projectile_speed(card)
	if age >= duration: queue_free()
	queue_redraw()
func _draw() -> void:
	if is_instance_valid(sludge_fx) or is_instance_valid(fear_fx): return
	var kind := PARAMS.kind(card)
	var tint := Color(0.3,0.8,1.0,0.75)
	if kind == "area":
		var center := direction*ground_distance
		var radius := PARAMS.area_radius(card)
		var delay := float(PARAMS.execution(card).get("delay",0.65))
		if age >= delay: draw_circle(center,radius,Color(0.3,0.8,1.0,0.25))
		draw_arc(center,radius,0,TAU,48,tint,3.0,true)
	elif kind in ["homing","projectile"]:
		if age < 0.25: return
		var d := minf(PARAMS.projectile_range(card),(age-0.25)*PARAMS.projectile_speed(card))
		var heading := direction
		if kind == "homing" and is_instance_valid(target):
			var turn := clampf(direction.angle_to(target.position-position),-PI/3.0,PI/3.0)
			heading = direction.rotated(turn*minf(1.0,d/160.0))
		draw_circle(heading*(30+d),14.0,tint)
	elif kind == "cone":
		if age < 0.4: return
		var points := PackedVector2Array([Vector2.ZERO])
		for i in range(13): points.append(direction.rotated(deg_to_rad(-30.0+5.0*i))*260.0)
		draw_colored_polygon(points,Color(0.3,0.8,1.0,0.35))
	elif kind == "heal":
		draw_arc(Vector2.ZERO, 38.0+age*25.0, 0, TAU, 48, Color(0.3,1.0,0.4,0.8), 4.0, true)
	elif kind == "melee":
		if age < 0.35: return
		var center := caster.position-position if is_instance_valid(caster) else Vector2.ZERO
		draw_arc(center,100.0,direction.angle()-PI/2.0,direction.angle()+PI/2.0,24,tint,5.0,true)
