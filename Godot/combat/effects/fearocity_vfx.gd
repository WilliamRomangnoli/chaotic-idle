extends Node2D
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const TORNADO = preload("res://combat/vfx/elements/air/library/fearocity_rebuild/fearocity_premium_visual.gd")
const VFX = preload("res://combat/effects/elemental_vfx.gd")
var direction := Vector2.RIGHT
var travel_range := 350.0
var speed := 700.0
var target: Node2D
var complete := false
var age := 0.0
var ending := -1.0
var end_time := 0.0
var head: Node2D
var authoritative: bool = false
var confirmed: bool = false
var launch_origin: Vector2
var tornado: Node2D
var rush: AudioStreamPlayer2D
func _ready() -> void:
	launch_origin = global_position
	head = Node2D.new()
	head.position = direction * PARAMS.PROJECTILE_OFFSET
	add_child(head)
	tornado = TORNADO.new()
	tornado.externally_driven = true
	tornado.formation_time = PARAMS.PROJECTILE_DELAY
	tornado.duration = PARAMS.PROJECTILE_DELAY + travel_range / maxf(speed, 1.0)
	tornado.visual_scale = 1.02
	head.add_child(tornado)
	rush = AudioStreamPlayer2D.new()
	rush.stream = preload("res://combat/vfx/elements/air/audio/fearocity_wind.wav")
	rush.volume_db = -19.0
	head.add_child(rush)
	rush.play()
func confirm_hit(at: Vector2) -> void:
	if confirmed or complete: return
	confirmed = true
	head.global_position = at
	if get_parent() is Node2D and get_parent().get_parent() is Node2D and get_parent().get_parent().y_sort_enabled:
		get_parent().global_position = at
		global_position = launch_origin
		head.global_position = at
	if ending < 0.0:
		finish_visual()
	else:
		ending = 0.0

func finish_visual() -> void:
	if ending >= 0.0: return
	ending = 0.0
	end_time = age
	if is_instance_valid(rush): rush.stop()
	VFX.burst(head,Vector2.UP,8 if OS.has_feature("web") or OS.has_feature("mobile") else 16,0.45,Color(1,0.45,0.08,0.8),Vector2(45,135),Vector2(1,3),180,Vector2(0,-35),true)
	VFX.burst(head,Vector2.UP,7 if OS.has_feature("web") or OS.has_feature("mobile") else 14,0.65,Color(0.5,0.4,0.32,0.6),Vector2(25,95),Vector2(2,6),180,Vector2.ZERO)
	var impact := AudioStreamPlayer2D.new()
	impact.stream = preload("res://combat/vfx/elements/air/audio/fearocity_impact.wav")
	impact.volume_db = -17.0
	head.add_child(impact)
	impact.play()
func _process(delta: float) -> void:
	age += delta
	if ending >= 0.0:
		ending += delta
		tornado.set_combat_time(end_time + ending, end_time)
		if ending >= 1.34:
			complete = true
			set_process(false)
		return
	if age >= PARAMS.PROJECTILE_DELAY:
		var d := minf(travel_range,(age-PARAMS.PROJECTILE_DELAY)*speed)
		var previous := head.global_position
		head.position = direction*(PARAMS.PROJECTILE_OFFSET+d)
		if get_parent() is Node2D and get_parent().get_parent() is Node2D and get_parent().get_parent().y_sort_enabled:
			var wrapper: Node2D = get_parent()
			var ground: Vector2 = head.global_position
			wrapper.global_position = ground
			global_position = launch_origin
			head.global_position = ground
		if d >= travel_range or (not authoritative and is_instance_valid(target) and Geometry2D.get_closest_point_to_segment(target.global_position,previous,head.global_position).distance_to(target.global_position) <= PARAMS.PROJECTILE_HIT_RADIUS):
			finish_visual()
	tornado.set_combat_time(age, end_time if ending >= 0.0 else PARAMS.PROJECTILE_DELAY + travel_range/maxf(speed,1.0))
