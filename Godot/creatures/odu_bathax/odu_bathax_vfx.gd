extends Node2D
var particles: Array[Dictionary] = []
var elapsed := 0.0
var previous := ""
var rng := RandomNumberGenerator.new()
var limit := 28
var effect_state := "idle"

func _ready() -> void:
	rng.randomize()
	show_behind_parent = true
	if OS.has_feature("web") or OS.has_feature("mobile"):
		limit = 14

func update_effects(delta: float, state: String, velocity: Vector2) -> void:
	effect_state = state
	if delta <= 0.0:
		return
	for i in range(particles.size()-1, -1, -1):
		var p: Dictionary = particles[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= 0.4:
			particles.remove_at(i)
		else:
			var pos: Vector2 = p["pos"]
			var drift: Vector2 = p["vel"]
			p["pos"] = pos + drift * delta
			particles[i] = p
	if state in ["walk", "walk_up", "walk_down", "run"] and velocity.length() > 20.0:
		elapsed += delta
		var fast := velocity.length() > 165.0
		if elapsed >= (0.085 if fast else 0.16):
			elapsed = 0.0
			_emit(-velocity.normalized(), 3 if fast else 2)
	elif state not in ["dash", "passive", "mugic"]:
		elapsed = 0.0
	if state != previous and state in ["dead", "punch", "hurt", "dash", "passive", "mugic"]:
		_emit(Vector2.ZERO, 6 if state in ["dead", "dash", "passive", "mugic"] else 3)
	if state in ["dash", "passive", "mugic"]:
		elapsed += delta
		if elapsed >= 0.09:
			elapsed = 0.0
			_emit(Vector2.ZERO, 2)
	previous = state
	queue_redraw()

func _emit(direction: Vector2, count: int) -> void:
	for i in range(count):
		if particles.size() >= limit:
			break
		var drift := direction * 18.0 + Vector2(rng.randf_range(-13.0,13.0), rng.randf_range(-8.0,8.0))
		particles.append({"pos":global_position + Vector2(rng.randf_range(-7.0,7.0),rng.randf_range(-3.0,3.0)), "vel":drift,"age":0.0,"size":rng.randf_range(1.5,3.0), "kind":effect_state})

func _draw() -> void:
	for p in particles:
		var t := clampf(float(p["age"])/0.4,0.0,1.0)
		var pos: Vector2 = p["pos"]
		var center := to_local(pos) + Vector2(0.0,-sin(t*PI)*4.0)
		var r := float(p["size"])*(1.0+t*0.5)
		var tint := Color(0.52,0.40,0.27,1.0)
		match str(p["kind"]):
			"dash": tint = Color(0.35,0.72,1.0)
			"punch": tint = Color(0.85,0.90,1.0)
			"passive": tint = Color(0.65,0.25,1.0)
			"mugic": tint = Color(0.72,0.43,0.20)
			"hurt": tint = Color(0.95,0.55,0.25)
		tint.a = (1.0-t)*0.60
		draw_rect(Rect2(center.round()-Vector2(r,r*0.5),Vector2(r*2.0,r)),tint)
