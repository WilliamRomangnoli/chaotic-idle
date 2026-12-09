extends Node2D
const PROJECTION = preload("res://combat/vfx/perspective.gd")
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")
var training_mechanics: bool = false
var card: int = 6
var visual_key: String = ""
var direction := Vector2.RIGHT
var ground_distance := 220.0
var caster: Node2D
var target: Node2D
var age := 0.0
var start := Vector2.ZERO
var sprite: Sprite2D
var wave_a: Sprite2D
var wave_b: Sprite2D
const ELEMENTAL_VFX = preload("res://combat/effects/elemental_vfx.gd")
const VFX_MANAGER = preload("res://combat/vfx/vfx_manager.gd")
const WATER_RIP = preload("res://combat/vfx/elements/water/water_rip_tide.gd")
const INFERNO_PREMIUM = preload("res://combat/vfx/elements/fire/library/inferno_gust_premium_v2/inferno_gust_visual.gd")
const VINE_PREMIUM = preload("res://combat/vfx/elements/earth/vine_snare_premium.gd")
const RUST_PREMIUM = preload("res://combat/vfx/elements/earth/rustoxic/rustoxic_visual.gd")
var rust_premium: Node2D
var inferno_premium: Node2D
var water_rip: Node2D
var torrent_tick := -1
var torrent_light: PointLight2D
var torrent_layers: Array[Sprite2D] = []
func _ready() -> void:
	visual_key = str(ATTACK_PARAMS.DB.CARDS.get(card, {}).get("key", ""))
	z_index = 50
	start = position
	if visual_key == "vine_snare":
		var vine = VINE_PREMIUM.new()
		vine.heading = direction.normalized()
		vine.reach = ground_distance
		vine.caster = caster
		add_child(vine)
		return
	if visual_key == "rustoxic":
		rust_premium = RUST_PREMIUM.new()
		rust_premium.heading = direction.normalized()
		rust_premium.reach = ATTACK_PARAMS.cone_range(card)
		rust_premium.travel = float(ATTACK_PARAMS.execution(card).get("duration", 0.75))
		add_child(rust_premium)
		return
	if visual_key == "inferno_gust":
		inferno_premium = INFERNO_PREMIUM.new()
		inferno_premium.heading = direction.normalized()
		inferno_premium.reach = ATTACK_PARAMS.cone_range(card)
		add_child(inferno_premium)
		return
	sprite = Sprite2D.new()
	sprite.texture = load("res://combat/shared/deck_sprites/" + visual_key + ".png")
	sprite.hframes = 7 if visual_key == "allmageddon" else 8 if visual_key == "rip_tide" else {"inferno_gust":6,"lightning_burst":7,"rustoxic":7,"torrent_of_flame":8}[visual_key] if visual_key in ["inferno_gust","lightning_burst","rustoxic","torrent_of_flame"] else 7 if visual_key in ["vine_snare","flash_kick"] else (5 if visual_key == "flash_mend" else 4)
	sprite.vframes = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	match visual_key:
		"allmageddon":
			sprite.scale = Vector2(0.56,0.56)
			sprite.position = Vector2(0,-65)
		"rip_tide":
			sprite.hide()
			water_rip = WATER_RIP.new()
			water_rip.heading = direction
			water_rip.distance = ground_distance
			water_rip.caster = caster
			add_child(water_rip)
		"inferno_gust","rustoxic":
			rotation = direction.angle()
			sprite.scale = Vector2(0.32,0.32)
			sprite.position = Vector2(0,-35)
		"torrent_of_flame":
			sprite.texture = preload("res://assets/attacks/torrent_flame_depth_v2.png")
			sprite.hframes = 8
			sprite.vframes = 2
			sprite.scale = Vector2(1.0, 1.0)
			sprite.rotation = 0.0
			sprite.position = Vector2(0, -70)
			sprite.hide()
			torrent_light = VFX_MANAGER.light(self, Color(1.0, 0.52, 0.20), 3.0)
		"lightning_burst":
			sprite.scale = Vector2(0.42,0.42) if visual_key == "lightning_burst" else Vector2(0.48,0.48)
			sprite.position = Vector2(0,-55)
		"flash_kick":
			rotation = direction.angle()
			sprite.scale = Vector2(0.32,0.32)
			sprite.position = Vector2(55,-35)
		"vine_snare":
			rotation = direction.angle()
			sprite.scale = Vector2(0.52,0.52)
			sprite.position = Vector2(98,-72)
			if training_mechanics:
				position = start + direction * ground_distance
				rotation = direction.angle() + PI/2.0
				sprite.position = Vector2(0,-35)
		"quick_exit": sprite.scale = Vector2(1.6, 1.2)
		"shriek_shock":
			sprite.scale = Vector2(1.6, 0.9)
			sprite.position = Vector2(145, 0)
			rotation = direction.angle()
		"spirit_gust":
			sprite.scale = Vector2(0.75, 0.75)
			rotation = direction.angle()
		"flashwarp": sprite.scale = Vector2(0.9, 0.9)
		"flash_mend":
			sprite.scale = Vector2(0.65, 0.65)
			sprite.position.y = 0
func _process(delta: float) -> void:
	age += delta
	if visual_key == "rustoxic":
		rust_premium.update_effect(age)
		if age >= 0.15 + rust_premium.travel + 10.0: queue_free()
		return
	if visual_key == "vine_snare":
		if age >= ATTACK_PARAMS.VINE_END: queue_free()
		return
	if visual_key == "inferno_gust":
		inferno_premium.update_effect(age)
		if age >= 0.95: queue_free()
		return
	if visual_key == "torrent_of_flame":
		_process_torrent()
		return
	if visual_key == "allmageddon":
		# Seven buildup frames, then impact and seven-frame dissipation.
		sprite.frame = mini(6,int(age/0.90*7.0)) if age < 0.90 else mini(13,7+int((age-0.90)/0.10))
		queue_redraw()
		if age >= 1.60: queue_free()
		return
	if visual_key == "rip_tide":
		water_rip.update_effect(age, delta)
		queue_redraw()
		if age >= 1.30: queue_free()
		return
	var duration := 0.52 if visual_key == "flash_kick" else 0.7 if visual_key in ["vine_snare","flash_kick"] else 0.8
	if visual_key in ["inferno_gust","rustoxic"]:
		duration = 0.95 if visual_key == "inferno_gust" else 1.05
		position = start + direction * (ATTACK_PARAMS.cone_range(card)) * clampf((age-0.15)/(0.65 if visual_key == "inferno_gust" else 0.75),0.0,1.0)
	elif visual_key in ["lightning_burst","torrent_of_flame"]:
		duration = 0.85 if visual_key == "lightning_burst" else 1.2
		queue_redraw()
	elif visual_key in ["spirit_gust","flashwarp"]:
		var limit := ATTACK_PARAMS.projectile_range(card)
		var speed := ATTACK_PARAMS.projectile_speed(card)
		duration = 0.25 + limit/speed
		var distance := minf(limit,maxf(0.0,age-0.25)*speed)
		var heading := direction
		if ATTACK_PARAMS.is_homing(card) and is_instance_valid(target):
			var turn := clampf(direction.angle_to(target.position-start+direction*30.0),-PI/3.0,PI/3.0)
			heading=direction.rotated(turn*minf(1.0,distance/160.0))
		position=start-direction*30.0+heading*(30.0+distance)
		rotation=heading.angle()
	elif visual_key == "flash_mend" and is_instance_valid(caster):
		position = caster.position
	var frame_count: int = {"inferno_gust":12,"lightning_burst":13,"rustoxic":14,"torrent_of_flame":15}[visual_key] if visual_key in ["inferno_gust","lightning_burst","rustoxic","torrent_of_flame"] else 13 if visual_key == "flash_kick" else 14 if visual_key == "vine_snare" else (10 if visual_key == "flash_mend" else 8)
	sprite.frame = mini(frame_count - 1, int(age / duration * frame_count))
	if visual_key in ["vine_snare","torrent_of_flame"]:
		queue_redraw()
		if age >= duration: sprite.hide()
		if age < (2.35 if visual_key == "vine_snare" else 2.60): return
	if age >= duration:
		queue_free()

func _process_torrent() -> void:
	var elapsed := age - ATTACK_PARAMS.TORRENT_START
	var duration := ATTACK_PARAMS.TORRENT_END - ATTACK_PARAMS.TORRENT_START
	if is_instance_valid(torrent_light):
		var envelope := smoothstep(0.0, 0.25, elapsed) * smoothstep(0.0, 0.35, duration - elapsed)
		torrent_light.energy = envelope * (0.65 + 0.08 * sin(age * 24.0))
	if elapsed >= 0.0:
		sprite.visible = elapsed < duration
		sprite.frame = clampi(int(elapsed / duration * 16.0), 0, 15)
	queue_redraw()
	if age >= ATTACK_PARAMS.TORRENT_END:
		queue_free()

func _draw() -> void:
	if visual_key == "torrent_of_flame" and age >= ATTACK_PARAMS.TORRENT_START:
		var radius := ATTACK_PARAMS.area_radius(card)
		var elapsed := age - ATTACK_PARAMS.TORRENT_START
		var fade := smoothstep(0.0, 0.25, elapsed) * smoothstep(0.0, 0.35, ATTACK_PARAMS.TORRENT_END - age)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.46))
		for i in range(5):
			draw_circle(Vector2.ZERO, radius * (0.85 - float(i) * 0.12), Color(1.0, 0.32, 0.04, 0.035 * fade))
		draw_set_transform(Vector2.ZERO)
		return
	if visual_key == "allmageddon":
		if age < 0.90:
			draw_circle(Vector2.ZERO,85.0,Color(0.8,0.25,0.12,0.12))
			draw_arc(Vector2.ZERO,85.0,0,TAU,64,Color(1.0,0.55,0.2,0.8),2.0,true)
			draw_arc(Vector2.ZERO,85.0,-PI/2,-PI/2+TAU*clampf(age/0.90,0,1),64,Color(1.0,0.9,0.5),4.0,true)
		elif age < 1.08:
			var fade := 1.0-(age-0.90)/0.18
			draw_arc(Vector2.ZERO,85.0*clampf((age-0.90)/0.18,0.1,1.0),0,TAU,64,Color(1.0,0.85,0.5,fade),3.0,true)
		return
	if visual_key == "rip_tide":
		if age < 0.80:
			draw_circle(direction*ground_distance,55.0,Color(0.15,0.55,1.0,0.12))
			draw_arc(direction*ground_distance,55.0,0,TAU,64,Color(0.3,0.8,1.0,0.75),2.0,true)
		return
	if visual_key not in ["lightning_burst","torrent_of_flame"]: return
	var delay := 0.40 if visual_key == "lightning_burst" else 0.60
	if age >= delay: return
	var radius := ATTACK_PARAMS.area_radius(card)
	var c := Color(1.0,0.65,0.2,0.65)
	draw_circle(Vector2.ZERO,radius,Color(1.0,0.45,0.15,0.12))
	draw_arc(Vector2.ZERO,radius,0,TAU,64,c,2.0,true)
	draw_arc(Vector2.ZERO,radius,0,TAU*clampf(age/delay,0,1),64,Color(1,0.9,0.5),3.0,true)
