extends Node2D
var particles: Array[Dictionary] = []
var elapsed := 0.0
var previous := ""
var rng := RandomNumberGenerator.new()
var limit := 28
var mugic_time := -1.0
var mugic_front: Node2D
var mugic_height := 0.0

func _ready() -> void:
	rng.randomize()
	mugic_front = Node2D.new()
	mugic_front.z_index = 1
	add_child(mugic_front)
	mugic_front.draw.connect(_draw_mugic_front)
	show_behind_parent = true
	if OS.has_feature("web") or OS.has_feature("mobile"):
		limit = 14

func update_effects(delta: float, state: String, velocity: Vector2) -> void:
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
	else:
		elapsed = 0.0
	if state != previous and state in ["dead", "punch"]:
		_emit(Vector2.ZERO, 6 if state == "dead" else 3)
	if state == "mugic":
		mugic_time = 0.0 if previous != "mugic" else minf(mugic_time + delta, 3.0)
	else:
		mugic_time = -1.0
	previous = state
	mugic_front.queue_redraw()
	queue_redraw()

func _emit(direction: Vector2, count: int) -> void:
	for i in range(count):
		if particles.size() >= limit:
			break
		var drift := direction * 18.0 + Vector2(rng.randf_range(-13.0,13.0), rng.randf_range(-8.0,8.0))
		particles.append({"pos":global_position + Vector2(rng.randf_range(-7.0,7.0),rng.randf_range(-3.0,3.0)), "vel":drift,"age":0.0,"size":rng.randf_range(1.5,3.0)})

func _draw() -> void:
	_draw_mugic_ground()
	for p in particles:
		var t := clampf(float(p["age"])/0.4,0.0,1.0)
		var pos: Vector2 = p["pos"]
		var center := to_local(pos) + Vector2(0.0,-sin(t*PI)*4.0)
		var r := float(p["size"])*(1.0+t*0.5)
		draw_rect(Rect2(center.round()-Vector2(r,r*0.5),Vector2(r*2.0,r)),Color(0.52,0.40,0.27,(1.0-t)*0.48))

# Visual clock only. No gameplay or network side effects.
func begin_mugic() -> void:
	mugic_time = 0.0
	previous = "mugic"

func _mugic_alpha() -> float:
	return smoothstep(0.0, 0.5, mugic_time) * (1.0 - smoothstep(2.55, 3.0, mugic_time))

func _draw_mugic_ground() -> void:
	if mugic_time < 0.0:
		return
	var a := _mugic_alpha()
	var pulse := 0.9 + 0.1 * sin(mugic_time * 8.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	for i in range(8, 0, -1):
		draw_circle(Vector2.ZERO, float(i) * 4.5 * pulse, Color(0.12, 0.38, 1.0, a * 0.035))
	for i in range(3):
		var phase := fposmod(mugic_time * 0.55 + float(i) / 3.0, 1.0)
		draw_arc(Vector2.ZERO, 13.0 + phase * 17.0, 0.0, TAU, 40, Color(0.35, 0.7, 1.0, a * sin(phase * PI) * 0.35), 1.0, true)
	for i in range(2):
		var t := (mugic_time - 2.05 - float(i) * 0.15) / 0.65
		if t >= 0.0 and t < 1.0:
			draw_arc(Vector2.ZERO, 12.0 + t * 43.0, 0.0, TAU, 48, Color(0.5, 0.85, 1.0, (1.0-t)*a*0.8), 1.5, true)
	draw_set_transform(Vector2.ZERO)

func _spirit_pos(phase: float, angle: float) -> Vector2:
	var radius := lerpf(19.0, 2.0, phase)
	return Vector2(cos(angle + phase * TAU) * radius, lerpf(-24.0, -86.0, phase) - mugic_height + sin(angle + phase * TAU) * radius * 0.18)

func _draw_mugic_front() -> void:
	if mugic_time < 0.0:
		return
	var a := _mugic_alpha()
	var flow := smoothstep(0.35, 0.85, mugic_time) * (1.0-smoothstep(2.15, 2.65, mugic_time))
	var count := 8 if limit == 14 else 16
	for i in range(count):
		var phase := fposmod(mugic_time * 0.78 + float(i) / float(count), 1.0)
		var angle := float(i) * 2.39996
		var opacity := sin(phase * PI) * a * flow
		var pos := _spirit_pos(phase, angle)
		for j in range(1, 4):
			var tail_phase := maxf(0.0, phase - float(j) * 0.025)
			var tail := _spirit_pos(tail_phase, angle)
			mugic_front.draw_line(tail, pos, Color(0.15, 0.55, 1.0, opacity * 0.22 / float(j)), 1.5, true)
			pos = tail
		pos = _spirit_pos(phase, angle).round()
		mugic_front.draw_circle(pos, 3.0, Color(0.15, 0.45, 1.0, opacity * 0.12))
		mugic_front.draw_rect(Rect2(pos, Vector2(2,2)), Color(0.65, 0.9, 1.0, opacity))
	var burst := (mugic_time - 2.05) / 0.75
	if burst >= 0.0 and burst < 1.0:
		for i in range(count):
			var angle := float(i) * TAU / float(count)
			var pos := Vector2(cos(angle)*burst*32.0, -35.0-mugic_height + sin(angle)*burst*20.0 - burst*12.0)
			mugic_front.draw_rect(Rect2(pos.round(), Vector2(2,2)), Color(0.65,0.9,1.0,a*(1.0-burst)))
