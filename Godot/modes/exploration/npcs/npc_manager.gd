extends Node2D
const ROOT = "res://modes/exploration/npcs/"
var actors: Array = []
var terrain
var player
var talking = null
var textures := {}
const ROUTINE = preload("res://modes/exploration/world_life/rotina_dos_moradores.gd")
const CLOCK = preload("res://modes/exploration/world_life/relogio.gd")
const AREAS = {"school":"human_school", "city":"human_city", "westernGrove":"human_grove", "route":"human_route", "lakeside":"human_lake"}
var routine
var map_key := ""
var agenda_timer := 0.0
var quest_state


func setup(key: String, map, avatar, quests = null) -> void:
	quest_state = quests
	map_key = key
	terrain = map
	player = avatar
	var data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "catalog.json"))
	var constants = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "routine_constants.json"))
	routine = ROUTINE.new(data, constants)
	for d in data:
		if d.map != key and not ROUTINE.participa(str(d.id)):
			continue
		var appointment := _appointment(d)
		var n := Node2D.new()
		var origin: Vector2 = appointment.point if appointment.map == key else player.position
		var found := false
		for radius in range(0, 161, 8):
			for angle in range(16):
				var p := origin + Vector2.RIGHT.rotated(angle * TAU / 16.0) * radius
				if not terrain._free(p) or p.distance_to(player.position) < 32:
					continue
				var occupied := false
				for other in actors:
					if other.node.visible and other.node.position.distance_to(p) < 24:
						occupied = true
				if not occupied:
					n.position = p
					found = true
					break
			if found:
				break
		if not found:
			n.free()
			continue
		# NPC nodes share the world's Y-sort with the avatar.
		get_parent().add_child(n)
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.position = Vector2(-52, -104)
		n.add_child(sprite)
		var label := Label.new()
		label.text = str(d.nome)
		label.position = Vector2(-65, -120)
		label.size.x = 130
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		n.add_child(label)
		var a := {"data":d, "node":n, "sprite":sprite, "home":n.position, "dir":int(d.direcao), "wait":randf_range(2,8), "target":n.position, "phase":0.0}
		actors.append(a)
		_frame(a, 0)
		_schedule(a)


func _appointment(d: Dictionary) -> Dictionary:
	var fallback := {"map": str(d.map), "point": Vector2(d.posicao[0], d.posicao[1]) * 2.0, "activity": ""}
	if not ROUTINE.participa(str(d.id)):
		return fallback
	# Keep story actors accessible until their dependent quests are completed.
	if str(d.id) in ["sansy", "gabriel", "leba", "duelista-patio", "cidade-0"] and (quest_state == null or quest_state.status("story-report") != "completed" or quest_state.status("hidden-notebook") != "completed"):
		return fallback
	var c: Dictionary = routine.onde(d, CLOCK.minutos_totais(), quest_state != null and quest_state.status("story-report") == "completed")
	return {"map": AREAS.get(c.area, ""), "point": c.ponto * 2.0, "activity": c.atividade}

func _schedule(a: Dictionary) -> void:
	var c := _appointment(a.data)
	var was_visible: bool = a.node.visible
	a.node.visible = c.map == map_key
	if not a.node.visible:
		return
	var point: Vector2 = c.point
	if terrain._free(point):
		a.home = point
		if not was_visible and point.distance_to(player.position) >= 32:
			a.node.position = point
			a.target = point
	if not str(c.activity).is_empty():
		a.node.get_child(1).text = str(a.data.nome) + " · " + str(c.activity)

func _frame(a: Dictionary, frame: int) -> void:
	var row: Array = a.data.frames[a.dir]
	var name: String = row[frame]
	if name.is_empty():
		name = row[0]
	if name.is_empty():
		name = a.data.frames[0][0]
	if name.is_empty():
		return
	if not textures.has(name):
		textures[name] = load(ROOT + "sprites/" + name)
	a.sprite.texture = textures[name]

func nearest(pos: Vector2):
	var best = null
	var distance := 68.0
	for a in actors:
		if not a.node.visible:
			continue
		var d: float = a.node.position.distance_to(pos)
		if d < distance:
			best = a
			distance = d
	return best

func _process(dt: float) -> void:
	agenda_timer += dt
	var refresh := agenda_timer >= 2.0
	if refresh:
		agenda_timer = 0.0
	for a in actors:
		if refresh and a != talking:
			_schedule(a)
		if a == talking or not a.node.visible:
			continue
		if a.wait > 0:
			a.wait -= dt
			if a.wait <= 0:
				a.target = a.home + Vector2(randf_range(-48,48), randf_range(-48,48))
			continue
		var pos: Vector2 = a.node.position
		var motion: Vector2 = a.target - pos
		if motion.length() < 2:
			a.wait = randf_range(3,9)
			_frame(a,0)
			continue
		var step: Vector2 = terrain.step(pos, motion.limit_length(48.0 * dt))
		var blocked := step.distance_to(player.position) < 24
		for other in actors:
			if other != a and other.node.visible and other.node.position.distance_to(step) < 22:
				blocked = true
				break
		if blocked or step.distance_to(pos) < 0.01:
			a.wait = randf_range(2,5)
			_frame(a,0)
			continue
		a.node.position = step
		a.dir = (1 if motion.x < 0 else 2) if absf(motion.x) > absf(motion.y) else (3 if motion.y < 0 else 0)
		a.phase += dt
		_frame(a, 1 + int(a.phase * 6) % 2)
