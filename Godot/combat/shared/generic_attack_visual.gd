extends Node2D
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const FIRE_ORB = preload("res://combat/vfx/elements/fire/orb.png")
var fire_pilot := false
const FIRE_TRAIL = preload("res://combat/vfx/elements/fire/fire_trail.gd")
var premium_trail: Node2D
var card: int
var direction := Vector2.RIGHT
var ground_distance := 0.0
var caster: Node2D
var target: Node2D
var age := 0.0
var launch_fx_done := false
var impact_done := false
var projectile_light: PointLight2D
var fire_shadow: Node2D
const FIRE_SHADOW = preload("res://combat/vfx/elements/fire/fire_shadow.gd")
const DEPTH = preload("res://combat/vfx/perspective.gd")
const IMPACT = preload("res://combat/vfx/projectile_impact.gd")
func _projectile_ground() -> Vector2:
	var d := minf(PARAMS.projectile_range(card), maxf(0.0, age-0.25)*PARAMS.projectile_speed(card))
	var heading := direction
	if PARAMS.kind(card) == "homing" and is_instance_valid(target):
		var turn := clampf(direction.angle_to(target.position-position),-PI/3.0,PI/3.0)
		heading = direction.rotated(turn*minf(1.0,d/160.0))
	return heading*(30+d)
func _projectile_height() -> float:
	if fire_pilot:
		return 20.0 + DEPTH.arc_height((age-0.25)*PARAMS.projectile_speed(card)/maxf(1.0,PARAMS.projectile_range(card)), 9.0) + sin(age*12.0)*1.5
	return 12.0 + DEPTH.arc_height((age-0.25)*PARAMS.projectile_speed(card)/maxf(1.0,PARAMS.projectile_range(card)), 12.0)

const UNIVERSAL_VFX = preload("res://combat/vfx/vfx_manager.gd")
var elemental_trail: Node2D
var visual_element := "neutral"
var sludge_fx: Node2D
var fear_fx: Node2D
const FEAR_VFX = preload("res://combat/effects/fearocity_vfx.gd")
const SLUDGE_VFX = preload("res://combat/effects/sludge_gush_vfx.gd")
const HAIL_VFX = preload("res://combat/vfx/elements/ice/hail_storm_visual.gd")
var hail_fx: Node2D
const EMBER_VFX = preload("res://combat/vfx/elements/fire/ember_swarm/ember_visual.gd")
var ember_fx: Node2D
const ASH_VFX = preload("res://combat/vfx/elements/earth/ash_torrent/ash_visual.gd")
var ash_fx: Node2D
const MEGA_VFX = preload("res://combat/vfx/elements/neutral/megaroar/mega_visual.gd")
var mega_fx: Node2D
const VIPER_VFX = preload("res://combat/vfx/elements/neutral/viperlash/viper_visual.gd")
var viper_fx: Node2D
const FROST_VFX = preload("res://combat/vfx/elements/ice/frost_blight/frost_visual.gd")
var frost_fx: Node2D
func _ready() -> void:
	z_index = 50
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "frost_blight":
		frost_fx = FROST_VFX.new()
		frost_fx.heading = direction.normalized()
		add_child(frost_fx)
		return
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "viperlash":
		viper_fx = VIPER_VFX.new()
		viper_fx.heading = direction.normalized()
		viper_fx.caster = caster
		viper_fx.target = target
		add_child(viper_fx)
		return
	if PARAMS.kind(card) == "radial":
		mega_fx = MEGA_VFX.new()
		add_child(mega_fx)
		return
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "ash_torrent":
		ash_fx = ASH_VFX.new()
		ash_fx.heading = direction.normalized()
		add_child(ash_fx)
		return
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "ember_swarm":
		ember_fx = EMBER_VFX.new()
		add_child(ember_fx)
		ember_fx.begin(direction * ground_distance, PARAMS.area_radius(card), float(PARAMS.execution(card).get("delay", 0.65)))
		return
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "hail_storm":
		z_index = 0
		hail_fx = HAIL_VFX.new()
		add_child(hail_fx)
		var cast_origin: Vector2 = global_position
		var storm_center: Vector2 = to_global(direction * ground_distance)
		global_position = storm_center
		hail_fx.begin(cast_origin, storm_center, PARAMS.area_radius(card), float(PARAMS.execution(card).get("delay", 0.65)))
		return
	fire_pilot = str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "flame_orb"
	if fire_pilot:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fire_shadow = FIRE_SHADOW.new()
		add_child(fire_shadow)
		fire_shadow.z_as_relative = false
		fire_shadow.z_index = 0
	visual_element = UNIVERSAL_VFX.element_for_card(PARAMS.DB.CARDS.get(card, {}))
	if not fire_pilot and PARAMS.kind(card) in ["homing", "projectile"] and str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) not in ["fearocity", "sludge_gush"]:
		elemental_trail = UNIVERSAL_VFX.trail(self, visual_element)
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "fearocity":
		fear_fx = FEAR_VFX.new()
		fear_fx.direction = direction.normalized()
		fear_fx.travel_range = PARAMS.projectile_range(card)
		fear_fx.speed = PARAMS.projectile_speed(card)
		fear_fx.target = target
		fear_fx.authoritative = has_meta("cast_time")
		if get_parent() is Node2D and get_parent().y_sort_enabled:
			z_index = 0
		add_child(fear_fx)
	if str(PARAMS.DB.CARDS.get(card, {}).get("key", "")) == "sludge_gush":
		sludge_fx = SLUDGE_VFX.new()
		sludge_fx.direction = direction.normalized()
		sludge_fx.travel_range = PARAMS.projectile_range(card)
		sludge_fx.speed = PARAMS.projectile_speed(card)
		sludge_fx.target = target
		add_child(sludge_fx)
# Visual-only termination on authoritative hit feedback.
func fearocity_hit_position() -> Vector2:
	if is_instance_valid(fear_fx) and is_instance_valid(fear_fx.head):
		return fear_fx.head.global_position
	return global_position

func confirm_fearocity_hit(at: Vector2) -> void:
	if is_instance_valid(fear_fx):
		fear_fx.confirm_hit(at)

func confirm_frost_hit(at: Vector2) -> void:
	if is_instance_valid(frost_fx): frost_fx.confirm_hit(frost_fx.to_local(at))

func finish_confirmed_hit() -> void:
	impact_done = true
	hide()
	set_process(false)
	queue_free()

func _process(delta: float) -> void:
	if is_instance_valid(frost_fx):
		if frost_fx.complete: queue_free()
		return
	if is_instance_valid(viper_fx):
		if viper_fx.complete: queue_free()
		return
	if is_instance_valid(mega_fx):
		if mega_fx.complete: queue_free()
		return
	if is_instance_valid(ember_fx):
		if ember_fx.complete: queue_free()
		return
	if is_instance_valid(ash_fx):
		ash_fx.update_effect(delta)
		if ash_fx.age >= 1.55: queue_free()
		return
	if is_instance_valid(hail_fx):
		if hail_fx.complete: queue_free()
		return
	if is_instance_valid(fear_fx):
		if fear_fx.complete: queue_free()
		return
	if is_instance_valid(sludge_fx):
		if sludge_fx.complete: queue_free()
		return
	age += delta
	var kind := PARAMS.kind(card)
	if not launch_fx_done and kind in ["homing", "projectile"] and age >= 0.25:
		launch_fx_done = true
		if fire_pilot and get_parent() is Node2D:
			premium_trail = FIRE_TRAIL.new()
			get_parent().add_child(premium_trail)
			premium_trail.follow(self)
		UNIVERSAL_VFX.elemental_burst(self, direction * 30.0, direction, visual_element, 8.0, 10)
	var duration := 0.65
	if kind == "area": duration = float(PARAMS.execution(card).get("delay",0.65))+0.25
	elif kind in ["homing","projectile"]: duration = 0.25+PARAMS.projectile_range(card)/PARAMS.projectile_speed(card)
	if kind in ["homing", "projectile"] and age >= 0.25:
		if is_instance_valid(fire_shadow):
			fire_shadow.position = _projectile_ground()
			fire_shadow.update_shadow(_projectile_height(), age)
		if is_instance_valid(elemental_trail):
			elemental_trail.sample(_projectile_ground() + DEPTH.lift(_projectile_height()))
		if not is_instance_valid(projectile_light) and not OS.has_feature("web") and not OS.has_feature("mobile"):
			projectile_light = UNIVERSAL_VFX.light(self, Color(1.0,0.48,0.12) if fire_pilot else Color(0.35,0.75,1.0), 0.65 if fire_pilot else 0.55)
		if is_instance_valid(projectile_light):
			projectile_light.position = _projectile_ground() + DEPTH.lift(_projectile_height())
			projectile_light.energy = (0.39 + 0.072 * sin(age * 19.0)) if fire_pilot else 0.35
	if age >= duration:
		if kind in ["homing", "projectile"] and not impact_done and is_instance_valid(get_parent()):
			impact_done = true
			if get_parent() is Node2D:
				UNIVERSAL_VFX.dissipate(get_parent(), get_parent().to_local(to_global(_projectile_ground() + DEPTH.lift(_projectile_height()))), ("flame_orb" if fire_pilot else visual_element), "range", direction)
		queue_free()
	queue_redraw()
func _draw() -> void:
	if is_instance_valid(frost_fx): return
	if is_instance_valid(viper_fx): return
	if is_instance_valid(mega_fx): return
	if is_instance_valid(ember_fx): return
	if is_instance_valid(ash_fx): return
	if is_instance_valid(hail_fx) or is_instance_valid(sludge_fx) or is_instance_valid(fear_fx): return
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
		var ground := _projectile_ground()
		var h := _projectile_height()
		var shadow := PackedVector2Array()
		var radii := DEPTH.shadow_scale(h)*12.0
		for i in range(24):
			var angle := TAU*float(i)/24.0
			shadow.append(ground+Vector2(cos(angle)*radii.x,sin(angle)*radii.y))
		if not fire_pilot: draw_colored_polygon(shadow,Color(0.05,0.04,0.03,0.26))
		var center := ground+DEPTH.lift(h)
		if fire_pilot:
			var frame := int(age * 24.0) % 24
			var source := Rect2((frame % 6) * 60, floori(float(frame) / 6.0) * 48, 60, 48)
			var heading := ground
			if heading.length_squared() < 0.001: heading = direction
			var pulse := 1.0 + 0.025 * sin(age * 19.0)
			draw_set_transform(center, heading.angle(), Vector2(pulse,pulse))
			draw_texture_rect_region(FIRE_ORB, Rect2(-74.88,-49.92,124.8,99.84), source)
			draw_set_transform(Vector2.ZERO)
			return
		draw_circle(center,19.0,Color(0.25,0.65,1.0,0.12))
		draw_circle(center,14.0,tint)
		draw_circle(center+Vector2(-3,-4),6.0,Color(0.75,0.95,1.0,0.8))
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
