extends Node2D
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const VISUAL = preload("res://combat/vfx/elements/water/tsunami_visual.gd")
const RESIDUE = preload("res://combat/vfx/elements/water/tsunami_residue.gd")
const FORM = preload("res://combat/vfx/elements/water/library/tsunami/tsunami_formation.png")
const RUSH = preload("res://combat/vfx/elements/water/audio/tsunami_rush.wav")
var heading := Vector2.RIGHT
var distance := 220.0
var caster: Node2D
var age := 0.0
var wave: Node2D
var impacted := false
var last_sample := -1000.0
var started := false
var low := OS.has_feature("web") or OS.has_feature("mobile")
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wave = VISUAL.new()
	wave.heading = heading
	add_child(wave)
	wave.hide()
	wave.active = false
func ground_at(u: float, _side: float) -> Vector2:
	return heading*distance*u
func spawn_residue(p: Vector2, collapse: bool) -> void:
	var parent := get_parent()
	if not is_instance_valid(parent): return
	var world := parent.get_parent() as Node2D
	if not is_instance_valid(world): return
	var count := 0
	for node in get_tree().get_nodes_in_group("tsunami_residue"):
		if node.get_parent() == world and not node.is_queued_for_deletion():
			count += 1
	if not collapse and count >= (10 if low else 18): return
	var fx = RESIDUE.new()
	fx.collapse = collapse
	fx.heading = heading
	world.add_child(fx)
	fx.global_position = to_global(p)
func update_effect(t: float, _delta: float) -> void:
	age = t
	var u := clampf((age-PARAMS.RIP_START)/PARAMS.RIP_TRAVEL,0.0,1.0)
	if age >= PARAMS.RIP_START and age < PARAMS.RIP_END:
		wave.show()
		wave.active = true
		wave.position = ground_at(u,0.0)
		wave.strength = lerpf(0.48,1.0,smoothstep(0.0,0.40,u))
		if not started:
			started = true
			var audio := AudioStreamPlayer2D.new()
			audio.stream = RUSH
			audio.volume_db = -16.0
			wave.add_child(audio)
			audio.finished.connect(audio.queue_free)
			audio.play()
		if u*distance-last_sample >= (30.0 if low else 18.0):
			last_sample = u*distance
			spawn_residue(wave.position,false)
	elif age >= PARAMS.RIP_END and not impacted:
		impacted = true
		wave.hide()
		wave.active = false
		spawn_residue(heading*distance,true)
	queue_redraw()
func _draw() -> void:
	if age >= PARAMS.RIP_START: return
	var t := clampf(age/PARAMS.RIP_START,0.0,1.0)
	var f := mini(7,floori(t*8.0))
	var size := Vector2.ONE*lerpf(48.0,105.0,t)
	var p := heading*18.0
	if is_instance_valid(caster): p += to_local(caster.global_position)
	draw_texture_rect_region(FORM,Rect2(p-Vector2(0.5,236.0/256.0)*size,size),Rect2(f*256,0,256,256))
