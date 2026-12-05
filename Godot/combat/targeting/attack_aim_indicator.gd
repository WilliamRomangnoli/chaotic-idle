extends Node2D
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")
var hud: BattleHud
func _ready() -> void:
	z_index = 5
func _process(_delta: float) -> void:
	queue_redraw()
func _draw() -> void:
	if not is_instance_valid(hud) or not is_instance_valid(hud.aim_actor) or hud.aim_index < 0 or not hud.combat_enabled:
		return
	var k := hud.aim_index
	var origin := to_local(hud.aim_actor.global_position)
	if hud.is_homing(k):
		var color: Color = Color(0.3, 1.0, 0.65, 0.8) if hud.homing_target_valid() else Color(1.0, 0.3, 0.3, 0.8)
		draw_arc(origin, hud.HOMING_RANGE, 0.0, TAU, 96, color, 2.0, true)
		if is_instance_valid(hud.aim_target) and hud.aim_target.visible:
			var center: Vector2 = to_local(hud.aim_target.to_global(Vector2(0.0, -55.0)))
			draw_arc(center, 32.0, 0.0, TAU, 48, color, 2.0, true)
			for axis in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(center + axis * 23.0, center + axis * 40.0, color, 2.0, true)
		return
	var d := hud.aim_direction.normalized()
	var lengths: Array = [520.0,180.0,170.0,70.0]
	var radii: Array = [40.0,80.0,90.0,0.0]
	if hud.frafdo:
		lengths = [350.0,180.0,350.0,70.0]
		radii = [55.0,85.0,90.0,0.0]
	if hud.aim_online:
		lengths = [350.0,150.0 if hud.frafdo else 90.0,350.0 if hud.frafdo else 170.0,52.0]
		radii = [55.0,85.0,90.0,71.5]
	var rock := not hud.frafdo and k == 0
	var pulse := hud.frafdo and k == 2
	if hud.aim_online and k < hud.attack_hand.size():
		var card: int = hud.attack_hand[k]
		if card == 51:
			var center := origin+d*hud.aim_distance
			draw_circle(center,ATTACK_PARAMS.ALLMAGEDDON_RADIUS,Color(0.3,1.0,0.65,0.15))
			draw_arc(center,ATTACK_PARAMS.ALLMAGEDDON_RADIUS,0,TAU,64,Color(0.3,1.0,0.65,0.8),2.0,true)
			return
		if card == 50:
			for sign_value in [-1.0,1.0]:
				var points := PackedVector2Array()
				for j in range(25):
					var u := float(j)/24.0
					points.append(origin+d*hud.aim_distance*u+d.orthogonal()*minf(ATTACK_PARAMS.RIP_CURVE,hud.aim_distance*ATTACK_PARAMS.RIP_CURVE/ATTACK_PARAMS.RIP_REFERENCE_RANGE)*sin(PI*u)*sign_value)
				draw_polyline(points,Color(0.3,1.0,0.65,0.65),3.0,true)
			draw_circle(origin+d*hud.aim_distance,55.0,Color(0.3,1.0,0.65,0.15))
			draw_arc(origin+d*hud.aim_distance,55.0,0,TAU,64,Color(0.3,1.0,0.65,0.8),2.0,true)
			return
		if card in [5,47,49] or (card >= 52 and ATTACK_PARAMS.kind(card) == "area"):
			var center := origin+d*hud.aim_distance
			var radius := ATTACK_PARAMS.area_radius(card)
			draw_circle(center,radius,Color(0.3,1.0,0.65,0.15))
			draw_arc(center,radius,0,TAU,64,Color(0.3,1.0,0.65,0.8),2.0,true)
			return
		if card in [46,48]:
			if hud.training_mechanics:
				var cone := PackedVector2Array([origin])
				for j in range(31):
					cone.append(origin + d.rotated(deg_to_rad(-30.0 + j * 2.0)) * (ATTACK_PARAMS.cone_range(card)))
				draw_colored_polygon(cone, Color(0.3,1.0,0.65,0.15))
				cone.append(origin)
				draw_polyline(cone, Color(0.3,1.0,0.65,0.8), 2.0, true)
				return
			var tip := origin+d*(ATTACK_PARAMS.cone_range(card))
			var side := d.orthogonal()*(35.0 if card == 46 else 45.0)
			var near_side := d.orthogonal()*(35.0 if card == 46 else 20.0)
			var poly := PackedVector2Array([origin+near_side,tip+side,tip-side,origin-near_side,origin+near_side])
			draw_colored_polygon(poly,Color(0.3,1.0,0.65,0.15))
			draw_polyline(poly,Color(0.3,1.0,0.65,0.8),2.0,true)
			return
		if card in [2,3,45] or (card >= 52 and ATTACK_PARAMS.kind(card) == "melee"):
			draw_circle(origin,ATTACK_PARAMS.MELEE_RADIUS,Color(0.3,1.0,0.65,0.15))
			draw_arc(origin,ATTACK_PARAMS.MELEE_RADIUS,0,TAU,64,Color(0.3,1.0,0.65,0.8),2.0,true)
			return
		if card == 44:
			if hud.training_mechanics:
				var center: Vector2 = origin + d * hud.aim_distance
				var side: Vector2 = d.orthogonal() * ATTACK_PARAMS.VINE_HALF_LENGTH
				var edge: Vector2 = d * ATTACK_PARAMS.VINE_HALF_WIDTH
				var wall := PackedVector2Array([center+side+edge,center-side+edge,center-side-edge,center+side-edge,center+side+edge])
				draw_colored_polygon(wall, Color(0.3,1.0,0.65,0.15))
				draw_polyline(wall, Color(0.3,1.0,0.65,0.8),2.0,true)
				return
			var tip := origin + d * (100.0 if card == 45 else 180.0)
			var edge := d.orthogonal() * (30.0 if card == 45 else 22.5)
			var poly := PackedVector2Array([origin+edge,tip+edge,tip-edge,origin-edge,origin+edge])
			draw_colored_polygon(poly,Color(0.3,1.0,0.65,0.15))
			draw_polyline(poly,Color(0.3,1.0,0.65,0.8),2.0,true)
			return
		rock = card == 1
		pulse = card == 4
		if card == 6:
			if hud.training_mechanics:
				draw_line(origin, origin-d*ATTACK_PARAMS.QUICK_EXIT_RETREAT, Color(0.3,1.0,0.65,0.8), 3.0,true)
			draw_circle(origin, ATTACK_PARAMS.QUICK_EXIT_RADIUS, Color(0.3,1.0,0.65,0.15))
			draw_arc(origin, ATTACK_PARAMS.QUICK_EXIT_RADIUS, 0, TAU, 64, Color(0.3,1.0,0.65,0.8), 2.0, true)
			return
		if card == 7 or (card >= 52 and ATTACK_PARAMS.kind(card) == "cone"):
			var cone := PackedVector2Array([origin])
			for j in range(31):
				cone.append(origin + d.rotated(deg_to_rad(-30.0 + j * 2.0)) * 260.0)
			draw_colored_polygon(cone, Color(0.3,1.0,0.65,0.15))
			cone.append(origin)
			draw_polyline(cone, Color(0.3,1.0,0.65,0.8), 2.0, true)
			return
		if card == 9 or (card >= 52 and ATTACK_PARAMS.kind(card) == "projectile"):
			draw_line(origin,origin+d*380.0,Color(0.3,1.0,0.65,0.8),3.0,true)
			return
		if card == 10:
			draw_circle(origin, 35.0, Color(0.3,1.0,0.65,0.2))
			return
		lengths[k] = 180.0 if card == 2 else (90.0 if card == 3 else (170.0 if card == 5 else 350.0))
		radii[k] = 85.0 if card in [2,3] else (90.0 if card == 5 else 55.0)
	if pulse:
		var points := PackedVector2Array([origin])
		for j in range(31):
			points.append(origin + d.rotated(deg_to_rad(-30.0 + j * 2.0)) * (270.0 if hud.aim_online else 350.0))
		draw_colored_polygon(points, Color(0.3,1.0,0.65,0.15))
		points.append(origin)
		draw_polyline(points, Color(0.3,1.0,0.65,0.8), 2.0, true)
		return
	if rock:
		var tip := origin + d * ATTACK_PARAMS.ROCK_RANGE
		var side := d.orthogonal() * ATTACK_PARAMS.ROCK_RANGE * tan(deg_to_rad(ATTACK_PARAMS.ROCK_HALF_ANGLE))
		var outline := PackedVector2Array([origin, tip-side, tip+side, origin])
		draw_colored_polygon(outline, Color(0.3,1.0,0.65,0.15))
		draw_polyline(outline, Color(0.3,1.0,0.65,0.8), 2.0, true)
		return
	var end := origin + d * float(lengths[k])
	var c := Color(0.3,1.0,0.65,0.8)
	var side := d.orthogonal() * 14.0
	draw_colored_polygon(PackedVector2Array([origin+side,end+side,end-side,origin-side]), Color(0.3,1.0,0.65,0.15))
	draw_line(origin+side,end+side,c,2.0,true)
	draw_line(origin-side,end-side,c,2.0,true)
	draw_line(end,end-d*18.0+side,c,2.0,true)
	draw_line(end,end-d*18.0-side,c,2.0,true)
	if float(radii[k]) > 0.0:
		draw_circle(end,float(radii[k]),Color(0.3,1.0,0.65,0.10))
		draw_arc(end,float(radii[k]),0,TAU,64,c,2.0,true)
