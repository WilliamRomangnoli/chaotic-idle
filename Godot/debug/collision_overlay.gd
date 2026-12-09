extends Node2D
const MAP = preload("res://world/visual/rebuild_remastered/training_map.gd")
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
var battle

func _ready() -> void:
	z_index = 100

func _process(_delta: float) -> void:
	if visible: queue_redraw()

func ring(p: Vector2, r: float, c: Color) -> void:
	draw_arc(p, r, 0.0, TAU, 48, c, 1.5, true)

func _draw() -> void:
	if not is_instance_valid(battle) or not battle.training: return
	var local = battle.local_battle
	if local == null: return
	if battle.location_key == "cordac_falls":
		for key in battle.world_chunks:
			for e in MAP.buckets.get(key, []):
				var ident := int(e[5])
				var p := Vector2(float(e[0]), float(e[1]))
				var r := MAP.prop_radius(e)
				var destroyed := MAP.fallen.has(ident)
				if e[4] and not destroyed:
					ring(p, r+6.0, Color(0.2,0.95,0.4,0.95))
				if MAP.trees.has(ident) and (not destroyed or float(MAP.fallen[ident][2]) > 0.0):
					ring(p, r, Color(1.0,0.75,0.15,0.95))
				if destroyed and not int(e[3]) in MAP.ROCK_IDS:
					var f: Array = MAP.fallen[ident]
					if float(f[2]) > 0.0:
						var end := p+Vector2(float(f[0]),float(f[1]))*float(e[2])*0.8
						draw_line(p,end,Color(0.75,0.3,1.0,0.28),2.0*(24.0+r),true)
						ring(p,24.0+r,Color(0.75,0.3,1.0))
						ring(end,24.0+r,Color(0.75,0.3,1.0))
		var edge := PackedVector2Array()
		for i in range(257):
			var a := TAU*float(i)/256.0
			var direction := Vector2.from_angle(a)
			var lo := 0.0
			var hi := 500.0
			for j in range(14):
				var mid := (lo+hi)*0.5
				if MAP.in_abyss(Vector2(2048,1455)+direction*mid): lo = mid
				else: hi = mid
			edge.append(Vector2(2048,1455)+direction*lo)
		draw_polyline(edge,Color(1.0,0.2,0.2),2.0,true)
	for actor in local.players:
		if float(actor.energy) <= 0.0: continue
		var p := Vector2(float(actor.x),float(actor.y))
		ring(p,float(local.CONTACT_RADIUS),Color(0.2,0.75,1.0,0.9))
		draw_circle(p,3.0,Color.WHITE)
	for wall in local.rock_walls:
		var heading: Vector2 = wall.dir
		for j in range(PARAMS.ROCK_PULSE_COUNT):
			var age := float(local.clock)-float(wall.start)-PARAMS.ROCK_FIRST_PULSE-j*PARAMS.ROCK_PULSE_INTERVAL
			if age < 0.0 or age >= 15.0: continue
			var points := PackedVector2Array()
			for corner in [Vector2(j*70.0,-18),Vector2((j+1)*70.0,-18),Vector2((j+1)*70.0,18),Vector2(j*70.0,18),Vector2(j*70.0,-18)]:
				points.append(Vector2(wall.origin)+Vector2(corner).rotated(heading.angle()))
			draw_polyline(points,Color(0.2,0.95,0.4),2.0,true)
