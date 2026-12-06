extends Node2D

@export var high_quality: bool = true
@export var active_seconds: float = 2.0
const SHEET = preload("res://combat/vfx/elements/air/library/fearocity_rebuild/fearocity_master_sequence.png")
const HEAT = preload("res://combat/vfx/elements/air/library/fearocity_rebuild/fearocity_heat.gdshader")
var age: float = 0.0
var externally_driven: bool = false
var formation_time: float = 0.25
var duration: float = 1.0
var visual_scale: float = 1.02
var combat_end: float = 1.0
var sprite: Sprite2D
var blend_sprite: Sprite2D
var heat_rect: ColorRect
var glow: PointLight2D
var impact_age: float = -1.0
const GROUND_ROWS = [190, 190, 190, 190, 190, 190, 198, 190, 201, 200, 201, 201, 200, 200, 200, 200, 201, 201, 201, 200, 201, 201, 201, 203, 201, 201, 201, 200, 201, 201, 201, 203, 201, 201, 201, 200, 201, 201, 201, 203, 201, 201, 201, 200, 201, 201, 201, 203, 203, 203, 205, 203, 192, 194, 190, 190, 190, 190, 190, 190, 210, 210, 210, 210]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	high_quality = high_quality and not OS.has_feature("web") and not OS.has_feature("mobile")
	if high_quality:
		heat_rect = ColorRect.new()
		heat_rect.position = Vector2(-100, -205)
		heat_rect.size = Vector2(200, 210)
		heat_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = HEAT
		heat_rect.material = mat
		add_child(heat_rect)
		glow = PointLight2D.new()
		var gradient: Gradient = Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0)])
		var tex: GradientTexture2D = GradientTexture2D.new()
		tex.gradient = gradient
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5,0.5)
		tex.fill_to = Vector2(1,0.5)
		tex.width = 128
		tex.height = 128
		glow.texture = tex
		glow.texture_scale = 2.0
		glow.color = Color(1,0.46,0.13)
		glow.position = Vector2(0,-40)
		add_child(glow)
	sprite = Sprite2D.new()
	sprite.texture = SHEET
	sprite.hframes = 8
	sprite.vframes = 8
	sprite.position = Vector2(0,-82)
	if externally_driven:
		scale = Vector2.ONE * visual_scale
	add_child(sprite)
	blend_sprite = Sprite2D.new()
	blend_sprite.texture = SHEET
	blend_sprite.hframes = 8
	blend_sprite.vframes = 8
	blend_sprite.position = sprite.position
	blend_sprite.modulate.a = 0.0
	add_child(blend_sprite)
	var wind_front: Node2D = Node2D.new()
	add_child(wind_front)
	wind_front.draw.connect(_draw_front_wind.bind(wind_front))
	set_meta("wind_front", wind_front)
	if externally_driven:
		set_combat_time(0.0, duration)

func _process(delta: float) -> void:
	if externally_driven:
		return
	age += delta
	var start_end: float = 16.0 / 24.0
	var end_active: float = start_end + maxf(active_seconds, 0.1)
	if age < start_end:
		sprite.frame = mini(15, int(age * 24.0))
	elif age < end_active:
		sprite.frame = 16 + int((age-start_end)*24.0) % 32
	else:
		sprite.frame = mini(63, 48 + int((age-end_active)*24.0))
		if age >= end_active + start_end:
			age = 0.0
	_refresh_effects()

func set_combat_time(time: float, end: float) -> void:
	age = maxf(time, 0.0)
	impact_age = age - end if age >= end else -1.0
	combat_end = end
	if not is_instance_valid(sprite):
		return
	if age >= end:
		sprite.frame = mini(63, 48 + int((age-end)*24.0))
		sprite.visible = age-end < 16.0/24.0
		sprite.modulate.a = clampf(1.0 - maxf(0.0, age-end-0.28)/0.39, 0.0, 1.0)
	elif age < formation_time:
		sprite.frame = mini(15, int(age/maxf(formation_time,0.001)*16.0))
	else:
		sprite.frame = 16 + int((age-formation_time)*24.0) % 32
	_refresh_effects()

func _refresh_effects() -> void:
	var strength: float = _strength()
	sprite.position.y = 128.0 - float(GROUND_ROWS[sprite.frame])
	if is_instance_valid(blend_sprite):
		blend_sprite.position.y = 128.0 - float(GROUND_ROWS[blend_sprite.frame])
	if is_instance_valid(blend_sprite):
		var active_start: float = formation_time if externally_driven else 16.0 / 24.0
		var active_end: float = combat_end if externally_driven else active_start + maxf(active_seconds, 0.1)
		var blending: bool = age >= active_start and age < active_end and sprite.frame >= 16 and sprite.frame < 48
		blend_sprite.visible = blending and sprite.visible
		if blending:
			var fraction: float = fposmod((age - active_start) * 24.0, 1.0)
			blend_sprite.frame = 16 + (sprite.frame - 15) % 32
			blend_sprite.position.y = 128.0 - float(GROUND_ROWS[blend_sprite.frame])
			blend_sprite.modulate.a = fraction * 0.55
			sprite.modulate.a = 1.0 - fraction * 0.30
		else:
			if impact_age < 0.0:
				sprite.modulate.a = 1.0
	if is_instance_valid(heat_rect):
		(heat_rect.material as ShaderMaterial).set_shader_parameter("strength", strength)
	if is_instance_valid(glow):
		glow.energy = strength * (0.65 + 0.12*sin(age*13.0))
	queue_redraw()
	var wind_front: Node2D = get_meta("wind_front", null) as Node2D
	if is_instance_valid(wind_front):
		wind_front.queue_redraw()

func _strength() -> float:
	if externally_driven:
		return clampf(minf(age/maxf(formation_time,0.001), (combat_end+16.0/24.0-age)*3.0),0.0,1.0)
	return clampf(minf(age*3.0, (16.0/24.0 + maxf(active_seconds,0.1) + 16.0/24.0-age)*3.0),0.0,1.0)

func _draw() -> void:
	var s: float = _strength()
	# Ground-only elliptical shadow and warm reflected light, no physics.
	for j in range(6 if high_quality else 3):
		var points: PackedVector2Array = PackedVector2Array()
		var radius: float = 62.0 - float(j) * 7.0
		for k in range(40):
			var a: float = TAU * float(k) / 40.0
			points.append(Vector2(cos(a) * radius, sin(a) * radius * 0.30 + 3.0))
		draw_colored_polygon(points, Color(0.08, 0.06, 0.04, 0.065 * s))
	for j in range(3 if high_quality else 2):
		var light_points: PackedVector2Array = PackedVector2Array()
		var radius: float = 72.0 - float(j) * 13.0
		for k in range(32):
			var a: float = TAU * float(k) / 32.0
			light_points.append(Vector2(cos(a) * radius, sin(a) * radius * 0.29))
		draw_colored_polygon(light_points, Color(0.95, 0.38, 0.08, 0.035 * s))
	var arc_count: int = 9 if high_quality else 5
	for i in range(arc_count):
		var angle: float = age * (4.0 + float(i % 3)) + float(i) * TAU / float(arc_count)
		var radius: float = 36.0 + float(i % 3) * 13.0 + sin(age * 5.0 + float(i)) * 4.0
		var pts: PackedVector2Array = PackedVector2Array()
		for k in range(13):
			var a: float = angle + float(k) * 0.065
			var r: float = radius + float(k) * 0.55
			pts.append(Vector2(cos(a) * r, sin(a) * r * 0.30).round())
		var alpha: float = (0.20 + 0.20 * sin(angle) * sin(angle)) * s
		draw_polyline(pts, Color(0.36, 0.29, 0.22, alpha), 3.0, false)
		draw_polyline(pts, Color(0.78, 0.70, 0.57, alpha), 1.0, false)
	var count: int = 36 if high_quality else 14
	for i in range(count):
		var phase: float = fposmod(age * (0.7 + float(i % 4) * 0.11) + float(i) * 0.618, 1.0)
		var a: float = age * 5.8 + float(i) * 2.399
		var r: float = 22.0 + phase * 72.0
		var p: Vector2 = Vector2(cos(a) * r, sin(a) * r * 0.32 - phase * 175.0).round()
		var alpha: float = sin(phase * PI) * s
		if i % 4 == 0:
			# Dust and small leaves spiral inward near the ground.
			var ground_r: float = 82.0 - phase * 62.0
			p = Vector2(cos(a) * ground_r, sin(a) * ground_r * 0.30 - phase * 32.0).round()
			draw_rect(Rect2(p, Vector2(3, 2)), Color(0.54, 0.43, 0.28, alpha * 0.7))
			if i % 8 == 0:
				draw_line(p, p + Vector2(cos(a), sin(a)) * 4.0, Color(0.49, 0.55, 0.25, alpha), 2.0)
		else:
			draw_rect(Rect2(p, Vector2(3, 2)), Color(0.96, 0.30, 0.06, alpha))
			draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, 1)), Color(1.0, 0.84, 0.36, alpha))
	if impact_age >= 0.0 and impact_age < 0.65:
		var t: float = impact_age / 0.65
		var fade: float = (1.0 - t) * (1.0 - t)
		for j in range(2):
			var radius: float = 18.0 + t * 100.0 + float(j) * 9.0
			var ring: PackedVector2Array = PackedVector2Array()
			for k in range(33):
				var a: float = TAU * float(k) / 32.0
				ring.append(Vector2(cos(a) * radius, sin(a) * radius * 0.32).round())
			draw_polyline(ring, Color(0.84, 0.72, 0.53, fade * 0.7), 2.0, false)
		var sparks: int = 20 if high_quality else 10
		for i in range(sparks):
			var a: float = float(i) * TAU / float(sparks)
			var r: float = 15.0 + t * (65.0 + float(i % 4) * 12.0)
			var p: Vector2 = Vector2(cos(a) * r, sin(a) * r * 0.32 - sin(t * PI) * (18.0 + float(i % 3) * 9.0)).round()
			draw_rect(Rect2(p, Vector2(3, 2)), Color(1.0, 0.45, 0.10, fade))

func _draw_front_wind(canvas: Node2D) -> void:
	var strength: float = _strength()
	var count: int = 5 if high_quality else 3
	for i in range(count):
		var phase: float = fposmod(age * 1.35 + float(i) / float(count), 1.0)
		var radius: float = 19.0 + phase * 65.0
		var angle: float = fposmod(age * 5.2 + float(i) * 1.7, PI)
		var points: PackedVector2Array = PackedVector2Array()
		for k in range(12):
			var a: float = angle + float(k) * 0.075
			var point: Vector2 = Vector2(cos(a) * radius + phase * 9.0, sin(a) * radius * 0.29 - phase * 155.0 - float(k) * 0.7)
			points.append(point.snapped(Vector2(2, 2)))
		var opacity: float = sin(phase * PI) * strength * 0.42
		canvas.draw_polyline(points, Color(0.32, 0.31, 0.29, opacity), 4.0, false)
		canvas.draw_polyline(points, Color(0.79, 0.77, 0.71, opacity), 2.0, false)
