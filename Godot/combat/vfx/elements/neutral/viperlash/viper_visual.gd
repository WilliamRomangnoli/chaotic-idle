extends Node2D
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const HEAD = [preload("res://combat/vfx/elements/neutral/viperlash/1_cabeca/cabeca_deitada_aberta.png"), preload("res://combat/vfx/elements/neutral/viperlash/1_cabeca/cabeca_deitada_fechada.png"), preload("res://combat/vfx/elements/neutral/viperlash/1_cabeca/cabeca_deitada_meio_aberta.png")]
const BODY = [preload("res://combat/vfx/elements/neutral/viperlash/2_corpo/corpo_pescoco.png")]
const PORTAL = [preload("res://combat/vfx/elements/neutral/viperlash/3_portal_da_mao/brilho_1.png"), preload("res://combat/vfx/elements/neutral/viperlash/3_portal_da_mao/brilho_2.png"), preload("res://combat/vfx/elements/neutral/viperlash/3_portal_da_mao/brilho_3.png"), preload("res://combat/vfx/elements/neutral/viperlash/3_portal_da_mao/brilho_4.png"), preload("res://combat/vfx/elements/neutral/viperlash/3_portal_da_mao/brilho_5.png"), preload("res://combat/vfx/elements/neutral/viperlash/3_portal_da_mao/brilho_6.png")]
const BITE = [preload("res://combat/vfx/elements/neutral/viperlash/4_mordida/vfx_mordida_1.png"), preload("res://combat/vfx/elements/neutral/viperlash/4_mordida/vfx_mordida_2.png"), preload("res://combat/vfx/elements/neutral/viperlash/4_mordida/vfx_mordida_3.png"), preload("res://combat/vfx/elements/neutral/viperlash/4_mordida/vfx_mordida_4.png"), preload("res://combat/vfx/elements/neutral/viperlash/4_mordida/vfx_mordida_5.png")]
const VENOM = [preload("res://combat/vfx/elements/neutral/viperlash/5_veneno/vfx_veneno_1.png"), preload("res://combat/vfx/elements/neutral/viperlash/5_veneno/vfx_veneno_2.png"), preload("res://combat/vfx/elements/neutral/viperlash/5_veneno/vfx_veneno_3.png"), preload("res://combat/vfx/elements/neutral/viperlash/5_veneno/vfx_veneno_4.png"), preload("res://combat/vfx/elements/neutral/viperlash/5_veneno/vfx_veneno_5.png"), preload("res://combat/vfx/elements/neutral/viperlash/5_veneno/vfx_veneno_6.png")]
const BUBBLES = [preload("res://combat/vfx/elements/neutral/viperlash/6_bolhas/vfx_bolhas_1.png"), preload("res://combat/vfx/elements/neutral/viperlash/6_bolhas/vfx_bolhas_2.png"), preload("res://combat/vfx/elements/neutral/viperlash/6_bolhas/vfx_bolhas_3.png"), preload("res://combat/vfx/elements/neutral/viperlash/6_bolhas/vfx_bolhas_4.png"), preload("res://combat/vfx/elements/neutral/viperlash/6_bolhas/vfx_bolhas_5.png"), preload("res://combat/vfx/elements/neutral/viperlash/6_bolhas/vfx_bolhas_6.png")]
var heading := Vector2.RIGHT
var caster: Node2D
var target: Node2D
var age := 0.0
var complete := false
var strike := Vector2.ZERO
var hand := Vector2.ZERO
var ground_hand := Vector2.ZERO
var ground_strike := Vector2.ZERO
var locked := false
var hit_visual := false
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _process(delta: float) -> void:
	age += delta
	if not locked:
		var origin := to_local(caster.global_position) if is_instance_valid(caster) else Vector2.ZERO
		var aim := heading.normalized()
		if aim.length_squared() < 0.01: aim = Vector2.RIGHT
		ground_hand = origin + aim * 18.0
		ground_strike = origin + aim * (PARAMS.PROJECTILE_OFFSET + PARAMS.projectile_range(59))
		hand = ground_hand + Vector2(0,-38.0)
		strike = ground_strike + Vector2(0,-16.0)
		locked = true
		hit_visual = true
	if age >= 1.35: complete = true
	queue_redraw()
func _sprite(tex: Texture2D, at: Vector2, size_factor: float, angle: float = 0.0, alpha: float = 1.0) -> void:
	var dims := tex.get_size() * size_factor
	draw_set_transform(at, angle)
	draw_texture_rect(tex, Rect2(-dims * 0.5, dims), false, Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
func _draw() -> void:
	if age >= 1.35: return
	var grow := smoothstep(0.0, 1.0, clampf(age / 0.35, 0.0, 1.0))
	var lash := smoothstep(0.0, 1.0, clampf((age - 0.62) / 0.18, 0.0, 1.0))
	lash *= 1.0 - smoothstep(0.0, 1.0, clampf((age - 0.94) / 0.17, 0.0, 1.0))
	var fade := 1.0 - smoothstep(0.0, 1.0, clampf((age - 1.12) / 0.23, 0.0, 1.0))
	var axis := heading.normalized()
	if axis.length_squared() < 0.01: axis = Vector2.RIGHT
	var side := axis.orthogonal()
	var paths: Array[PackedVector2Array] = []
	var shadows: Array[PackedVector2Array] = []
	for j in range(7):
		var branch := float(j - 3)
		var points := PackedVector2Array()
		var ground := PackedVector2Array()
		for k in range(41):
			var t := float(k) / 40.0
			var coil := hand + axis * (t * 19.0 + sin(t * TAU - age * 5.0) * sin(t * PI) * 13.0) + side * branch * 2.8 * t - Vector2(0, t * (40.0 + branch * 2.0))
			var extended := hand.lerp(strike, t * (1.0 - absf(branch) * 0.018)) + side * branch * 12.0 * pow(t, 1.5) - Vector2(0, sin(t * PI) * (18.0 + branch * 2.0))
			var p := hand.lerp(coil.lerp(extended, lash), grow)
			points.append(p)
			ground.append(ground_hand.lerp(ground_hand.lerp(ground_strike, t * (1.0 - absf(branch) * 0.018)) + side * branch * 12.0 * pow(t, 1.5), lash * grow))
		paths.append(points)
		shadows.append(ground)
	for ground in shadows:
		draw_polyline(ground, Color(0.04, 0.025, 0.06, 0.34 * fade * grow), 7.2, false)
	# Soft ground shadows and restrained magical charge.
	var charge := grow * fade * (1.0 - lash * 0.65)
	for i in range(3):
		draw_arc(hand, 9.0 + float(i) * 5.0, age * 3.0 + float(i), age * 3.0 + float(i) + PI * 1.3, 24, Color(0.65, 0.29, 0.92, charge * 0.22), 1.5, false)
	_sprite(PORTAL[clampi(int(age / 0.09), 0, PORTAL.size() - 1)], hand, 0.45, 0.0, fade * grow)
	for i in range(12):
		var phase := float(i) * TAU / 12.0 + age * 3.5
		var mote := hand + Vector2(cos(phase) * 15.0, sin(phase) * 9.0 - 8.0)
		draw_rect(Rect2(mote, Vector2(2, 2)), Color(0.78, 0.49, 1.0, charge * 0.65))
	# Short-lived lash trails behind the textured bodies.
	var trail := sin(clampf((age - 0.62) / 0.32, 0.0, 1.0) * PI) * fade
	for points in paths:
		var echo := PackedVector2Array()
		for k in range(points.size()):
			echo.append(points[k] - axis * (float(k) / 40.0) * 9.0)
		draw_polyline(echo, Color(0.57, 0.24, 0.82, trail * 0.24), 3.0, false)
	for j in range(7):
		var points := paths[j]
		for k in range(40):
			var a := points[k]
			var b := points[k + 1]
			var length := a.distance_to(b)
			if length < 0.01: continue
			var width := lerpf(8.4, 5.64, float(k) / 40.0) * grow
			draw_set_transform((a + b) * 0.5, (b - a).angle())
			draw_texture_rect(BODY[0], Rect2(Vector2(-length * 0.5 - 0.7, -width * 0.5), Vector2(length + 1.4, width)), false, Color(1, 1, 1, fade))
			draw_set_transform(Vector2.ZERO)
		var tangent := (points[40] - points[37]).normalized()
		if tangent.length_squared() < 0.01: tangent = axis
		var head_index := 0 if age >= 0.76 and age < 0.99 else (2 if age >= 0.62 and age < 1.12 else 1)
		_sprite(HEAD[head_index], points[40] + tangent * 4.0, 0.525 * grow, tangent.angle(), fade)
	if age >= 0.80 and age < 1.12:
		var frame := clampi(int((age - 0.80) / 0.06), 0, 4)
		for j in range(7):
			var at := paths[j][40]
			var impact_fade := 1.0 - smoothstep(0.0, 1.0, clampf((age - 0.84) / 0.28, 0.0, 1.0))
			_sprite(BITE[frame], at, 0.45, axis.angle(), 0.8 * impact_fade)
			_sprite(VENOM[frame], at, 0.55, 0.0, 0.65 * impact_fade)
		_sprite(BUBBLES[frame], strike, 0.7, 0.0, 0.7 * fade)

	# Deterministic impact motes, with gravity and a fading ground shadow.
	if age >= 0.80:
		var elapsed := age - 0.80
		for i in range(28):
			var life := 0.25 + float(i % 5) * 0.055
			var progress := elapsed / life
			if progress >= 1.0: continue
			var angle := float(i) * 2.399963
			var velocity := Vector2(cos(angle), sin(angle)) * (25.0 + float(i % 7) * 7.0)
			var base := strike + side * float(i % 7 - 3) * 10.0 + velocity * elapsed
			var height := sin(progress * PI) * (8.0 + float(i % 4) * 4.0)
			var opacity := (1.0 - progress) * fade
			draw_circle(base + Vector2(0, 16), 2.0, Color(0.03, 0.02, 0.04, opacity * 0.22))
			var tint := Color(0.55, 0.86, 0.23, opacity) if i % 3 == 0 else Color(0.78, 0.43, 0.96, opacity)
			draw_rect(Rect2(base - Vector2(0, height), Vector2(2, 2)), tint)
