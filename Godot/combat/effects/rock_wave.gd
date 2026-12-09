class_name RockWave
extends Node2D

signal hit(target: Node)
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const FPS := 12.0
var damage: float = 0.0
var direction := Vector2.RIGHT
var _t := 0.0
var _wave := 0
var _hit_targets: Dictionary = {}
var _shake_camera: Camera2D
var _shake_applied := Vector2.ZERO
var _shake_age := 1.0
var _quality := 2

func _clear_shake() -> void:
	if is_instance_valid(_shake_camera):
		_shake_camera.offset -= _shake_applied
	_shake_applied = Vector2.ZERO

func _exit_tree() -> void:
	_clear_shake()

func _ready() -> void:
	direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	var default_quality := 1 if OS.has_feature("web") or OS.has_feature("mobile") else 2
	_quality = clampi(int(ProjectSettings.get_setting("chaotic/vfx/rock_wave_quality", default_quality)), 0, 2)
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Visuals remain children of the cast so interception cancels them.

func _process(delta: float) -> void:
	_t += delta
	_update_shake(delta)
	while _wave < PARAMS.ROCK_PULSE_COUNT and _t >= PARAMS.ROCK_FIRST_PULSE + _wave * PARAMS.ROCK_PULSE_INTERVAL:
		# The caller already offsets the cast by 40 px. Keep existing hit geometry.
		var center := direction * ((_wave + 0.5) * PARAMS.ROCK_PULSE_SPACING - 40.0)
		_spawn_burst(center, _wave)
		_shake_age = 0.0
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy is Node2D and PARAMS.rock_contains(to_local(enemy.global_position) + direction * 40.0, direction, _wave):
				if _hit_targets.has(enemy.get_instance_id()):
					continue
				_hit_targets[enemy.get_instance_id()] = true
				hit.emit(enemy)
				if damage > 0.0 and enemy.has_method("take_damage"):
					enemy.call("take_damage", damage)
		_wave += 1
	# Keep visual children owned by this cast so interception cancels them too.
	if _t >= PARAMS.ROCK_FIRST_PULSE + (PARAMS.ROCK_PULSE_COUNT - 1) * PARAMS.ROCK_PULSE_INTERVAL + 15.65:
		queue_free()



# Official Rock Wave visual: persistent barrier, then crumble.
const IMPACT_FX = preload("res://combat/effects/rock_wave_v2_impact.gd")
const RUPTURE_SOUND = "res://combat/vfx/elements/earth/rock_wave_v2/rupture.wav"
const BREAK_SOUND = "res://combat/vfx/elements/earth/rock_wave_v2/break.wav"

func _update_shake(delta: float) -> void:
	_clear_shake()
	_shake_age += delta
	if not bool(ProjectSettings.get_setting("chaotic/vfx/rock_wave_camera_shake", false)) or _shake_age >= 0.18:
		return
	_shake_camera = get_viewport().get_camera_2d()
	if not is_instance_valid(_shake_camera) or _shake_camera.global_position.distance_to(global_position) > 280.0:
		return
	var strength := lerpf(0.65, 1.6, clampf(float(_wave) / float(PARAMS.ROCK_PULSE_COUNT), 0.0, 1.0)) * (1.0 - _shake_age / 0.18)
	_shake_applied = Vector2(sin(_shake_age * 105.0), cos(_shake_age * 83.0)) * strength
	_shake_camera.offset += _shake_applied

func _play_earth_sound(at: Vector2, sound_path: String, pitch: float) -> void:
	if not bool(ProjectSettings.get_setting("chaotic/vfx/rock_wave_audio", true)):
		return
	if not ResourceLoader.exists(sound_path, "AudioStream"):
		return
	if _audio_active >= (4 if _quality < 2 else 8):
		return
	if not _audio_cache.has(sound_path):
		_audio_cache[sound_path] = ResourceLoader.load(sound_path, "AudioStream")
	var stream := _audio_cache[sound_path] as AudioStream
	if stream == null:
		return
	var audio := AudioStreamPlayer2D.new()
	audio.stream = stream
	audio.position = at
	audio.volume_db = -17.0
	audio.pitch_scale = pitch
	audio.max_distance = 480.0
	add_child(audio)
	_audio_active += 1
	audio.finished.connect(func():
		_audio_active = maxi(0, _audio_active - 1)
		audio.queue_free())
	audio.play()

func v2_impact_near(at: Vector2) -> bool:
	if is_queued_for_deletion(): return false
	for child in get_children():
		if child is IndividualStone and child.visible and child.age >= 0.0 and child.age < IndividualStone.BREAK_END and child.global_position.distance_to(at) <= 38.0:
			return true
	return false

func v2_confirm_impact(at: Vector2, intercepted: bool) -> void:
	var effect := IMPACT_FX.new()
	effect.intercepted = intercepted
	effect.quality = _quality
	get_parent().add_child(effect)
	effect.global_position = at

func _spawn_burst(_center: Vector2, pulse: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24000 + pulse
	get_tree().create_timer(IndividualStone.RISE_START, false).timeout.connect(func():
		if is_inside_tree() and not is_queued_for_deletion():
			_play_earth_sound(_center, RUPTURE_SOUND, 0.92 + float(pulse % 3) * 0.08))
	get_tree().create_timer(IndividualStone.BREAK_START, false).timeout.connect(func():
		if is_inside_tree() and not is_queued_for_deletion():
			_play_earth_sound(_center, BREAK_SOUND, 0.95 + float(pulse % 3) * 0.06))
	# Staggered, overlapping ridge with a continuous lateral meander.
	for i in range(2):
		var phase := float(pulse) * 2.0 + float(i)
		var forward := (float(pulse) + (0.18 if i == 0 else 0.66)) * PARAMS.ROCK_PULSE_SPACING
		var progress := clampf(forward / PARAMS.ROCK_RANGE, 0.0, 1.0)
		var crest := lerpf(1.02, 1.72, progress) * rng.randf_range(0.91, 1.12)
		var spine := sin(phase * 1.13) * 5.5 + rng.randf_range(-2.0, 2.0)
		var delay := float(i) * PARAMS.ROCK_PULSE_INTERVAL * 0.46
		var side := -1.0 if sin(phase * 1.7 + 0.4) < 0.0 else 1.0
		_add_wave_stone(rng, forward, spine, crest, delay, false)
		_add_wave_stone(rng, forward - rng.randf_range(3.0, 8.0), spine + side * rng.randf_range(9.0, 14.0), crest * rng.randf_range(0.66, 0.83), delay + 0.018, true)
		if _quality == 2 or i == 0:
			_add_wave_stone(rng, forward + rng.randf_range(-7.0, 2.0), spine - side * rng.randf_range(10.0, 17.0), crest * rng.randf_range(0.48, 0.68), delay + 0.035, true)
		if _quality == 2:
			_add_wave_stone(rng, forward - PARAMS.ROCK_PULSE_SPACING * 0.23, spine + side * rng.randf_range(16.0, 21.0), crest * rng.randf_range(0.32, 0.46), delay + 0.045, true)

func _add_wave_stone(rng: RandomNumberGenerator, forward: float, lateral: float, extent: float, delay: float, edge: bool) -> void:
	var rock: IndividualStone
	for child in get_children():
		if child is IndividualStone and not child.visible:
			rock = child
			break
	if rock == null:
		rock = IndividualStone.new()
	var bounded_forward := clampf(forward, 0.0, PARAMS.ROCK_RANGE)
	var bounded_lateral := clampf(lateral, -PARAMS.ROCK_LINE_HALF_WIDTH, PARAMS.ROCK_LINE_HALF_WIDTH)
	rock.position = direction * (bounded_forward - 40.0) + direction.orthogonal() * bounded_lateral
	var chosen := rng.randi_range(0, VARIANT_MAX)
	if chosen == _last_crest_variant:
		chosen = (chosen + rng.randi_range(1, VARIANT_MAX)) % (VARIANT_MAX + 1)
	_last_crest_variant = chosen
	rock.variant = chosen
	rock.extent = extent
	rock.age = -delay
	rock.height_factor = rng.randf_range(0.78, 0.95) if edge else rng.randf_range(1.25, 1.52)
	rock.lean = rng.randf_range(-0.13, 0.13) + direction.x * (0.07 if edge else 0.04)
	rock.quality = EARTH_LIBRARY.particle_quality(get_tree().get_nodes_in_group("earth_vfx_active_stone").size(), _quality)
	rock.wave_direction = direction
	rock.z_index = 0
	rock.y_sort_enabled = false
	if rock.get_parent() == null:
		add_child(rock)
	else:
		rock.restart()

var _last_crest_variant := -1
var _audio_cache: Dictionary = {}
var _audio_active := 0
const VARIANT_MAX := 11
const EARTH_LIBRARY = preload("res://combat/vfx/elements/earth/earth_vfx_library.gd")

class IndividualStone extends Node2D:
	const LIBRARY = preload("res://combat/vfx/elements/earth/earth_vfx_library.gd")
	const CRACK = preload("res://combat/vfx/elements/earth/rock_wave_v2/rachadura.png")
	const DUST = [preload("res://combat/vfx/elements/earth/rock_wave_v2/poeira_01.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/poeira_02.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/poeira_03.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/poeira_04.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/poeira_05.png")]
	const DEBRIS = [preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_01.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_02.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_03.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_04.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_05.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_06.png")]
	var variant := 0
	var extent := 1.0
	const RISE_START := 0.055
	const RISE_END := 0.255
	const BREAK_START := 15.0
	const BREAK_END := 15.28
	const LIFE := 15.48
	var height_factor := 1.0
	var lean := 0.0
	var age := 0.0
	var quality := 2
	var wave_direction := Vector2.RIGHT
	var fissures: Array[PackedVector2Array] = []
	var soil := Color(0.48, 0.34, 0.20)
	var dust_tint := Color.WHITE
	var surface_tint := Color(0.48, 0.34, 0.20)
	var scattered: Array[Vector2] = []
	var ground: Node2D
	var shadow: Node2D
	var stone: Sprite2D
	var last_frame := -1
	var collapse_side := 1.0
	var mass := 1.0
	var base_tint := Color.WHITE
	var cinematic := false
	var redraw_elapsed := 0.0
	var resting := false
	func _ready() -> void:
		ground = Node2D.new()
		ground.z_index = -1
		ground.draw.connect(_draw_ground)
		add_child(ground)
		shadow = Node2D.new()
		shadow.z_index = -1
		shadow.draw.connect(_draw_shadow)
		add_child(shadow)
		stone = Sprite2D.new()
		stone.centered = true
		stone.offset = Vector2(0, -32)
		stone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		stone.draw.connect(_draw_surface_cracks)
		add_child(stone)
		restart()
	func restart() -> void:
		fissures.clear()
		scattered.clear()
		# Configurable map palette; no GPU readback or terrain mutation.
		surface_tint = Color(ProjectSettings.get_setting("chaotic/vfx/earth_ground_tint", Color(0.48, 0.40, 0.27)))
		soil = surface_tint.darkened(0.12)
		dust_tint = Color.WHITE.lerp(surface_tint.lightened(0.45), 0.45)
		last_frame = -1
		redraw_elapsed = 1.0
		resting = false
		show()
		set_process(true)
		add_to_group("earth_vfx_active_stone")
		var rng := RandomNumberGenerator.new()
		rng.seed = variant * 7919 + int(position.x * 31.0 + position.y * 17.0)
		for i in range(5 if quality == 2 else 3):
			var a := float(i) * TAU / float(5 if quality == 2 else 3) + rng.randf_range(-0.48, 0.48) + wave_direction.angle()
			var pts := PackedVector2Array([Vector2.ZERO])
			for j in range(1, 5):
				var r := (float(j) * 5.0 + rng.randf_range(-1.4, 1.4)) * extent
				a += rng.randf_range(-0.22, 0.22)
				pts.append(Vector2(cos(a)*r, sin(a)*r*0.48).round() + Vector2(rng.randf_range(-2,2), rng.randf_range(-1,1)).round())
			fissures.append(pts)
			var tip := pts[2]
			fissures.append(PackedVector2Array([tip, tip + Vector2(cos(a+0.8),sin(a+0.8)*0.48)*8.0*extent]))
		for i in range(5 if quality == 2 else 2):
			var angle := rng.randf_range(0.0, TAU)
			var radius := rng.randf_range(10.0, 24.0) * extent
			scattered.append(Vector2(cos(angle), sin(angle) * 0.45) * radius)
		stone.texture = LIBRARY.stone_frame(variant, 0)
		mass = clampf(extent * height_factor, 0.45, 2.6)
		collapse_side = -1.0 if variant % 2 == 0 else 1.0
		stone.position = Vector2.ZERO
		stone.rotation = lean
		base_tint = Color(1.0, 0.98, 0.94).lerp(Color(0.88, 0.88, 0.86), float(variant % 4) / 3.0)
		base_tint = base_tint.lerp(surface_tint.lightened(0.65), 0.14)
		stone.modulate = base_tint
		cinematic = quality > 0 and height_factor >= 1.25
		stone.scale = Vector2(extent, extent * height_factor)
		stone.visible = false
		queue_redraw()
		ground.queue_redraw()
		shadow.queue_redraw()
	func _process(delta: float) -> void:
		age += delta
		if age >= LIFE:
			hide()
			remove_from_group("earth_vfx_active_stone")
			set_process(false)
			return
		if age >= 0.65 and age < BREAK_START - 0.22:
			if resting:
				return
			resting = true
			redraw_elapsed = 1.0
		stone.visible = age >= RISE_START and age < BREAK_END
		var frame := 5
		if age < RISE_END:
			var rise := clampf((age - RISE_START) / (RISE_END - RISE_START), 0.0, 1.0)
			frame = clampi(int(pow(rise, lerpf(1.25, 2.6, mass / 2.6)) * 5.0), 0, 4)
		elif age >= BREAK_START:
			var collapse := clampf((age - BREAK_START) / (BREAK_END - BREAK_START), 0.0, 1.0)
			frame = 6 + clampi(int(pow(collapse, 1.35) * 6.0), 0, 5)
		var emergence := smoothstep(RISE_START, RISE_END, age)
		var collapse_amount := smoothstep(BREAK_START, BREAK_END, age)
		var recoil := sin(emergence * PI) * (0.05 + mass * 0.025)
		stone.rotation = lean * emergence + wave_direction.x * recoil + collapse_side * collapse_amount * 0.19
		# Keep vertical sprite axis in screen space; cast direction only affects lean.
		stone.position = Vector2(collapse_side * collapse_amount * 3.0 * extent, collapse_amount * 2.0 * extent).round()
		stone.scale = Vector2(extent * (1.0 + recoil * 0.35), extent * height_factor * (1.0 - recoil * 0.4 - collapse_amount * 0.12))
		var peak := sin(clampf((age - RISE_START) / 0.16, 0.0, 1.0) * PI)
		stone.modulate = base_tint.lerp(Color(1.0, 1.0, 0.92), peak * 0.55) if cinematic else base_tint
		if frame != last_frame:
			stone.texture = LIBRARY.stone_frame(variant, frame)
			last_frame = frame
		redraw_elapsed += delta
		if quality == 2 or redraw_elapsed >= 1.0 / 30.0:
			redraw_elapsed = 0.0
			queue_redraw()
			ground.queue_redraw()
			shadow.queue_redraw()
			stone.queue_redraw()
	func _draw() -> void:
		if age < 0.0: return

		_draw_impact(age - RISE_START, 1.0, 0)
		_draw_impact(age - BREAK_START, 0.65, 1)
		_draw_break_fragments(age - BREAK_START)
		if cinematic:
			_draw_secondary_burst(age - RISE_START - 0.09)

	func _draw_shadow() -> void:
		if age < RISE_START or age >= LIFE:
			return
		var rise := smoothstep(RISE_START, RISE_END, age)
		var fall := 1.0 - smoothstep(BREAK_START, BREAK_END, age)
		var height := extent * height_factor * rise * fall
		var opacity := rise * (1.0 - smoothstep(BREAK_START, LIFE, age))
		# Fixed upper-left world light: never rotate the shadow with cast direction.
		var offset := Vector2(13.0, 7.0) * height
		# Project a continuous ground shadow from the foot toward the lower right.
		var shadow_width := 9.0 * extent
		var side := Vector2(-0.47, 0.88) * shadow_width
		shadow.draw_colored_polygon(PackedVector2Array([-side, side, offset + side * 0.65, offset - side * 0.65]), Color(0.12, 0.09, 0.06, opacity * 0.13))
		var radius := 13.0 * extent
		var layers := 3 if quality == 2 else 1
		for i in range(layers):
			var spread := 1.0 + float(i) * 0.19
			shadow.draw_set_transform(offset * spread, 0.0, Vector2(1.0 + height * 0.22, 0.46))
			shadow.draw_circle(Vector2.ZERO, radius * spread, Color(0.12, 0.09, 0.06, opacity * 0.14 / float(layers)))
		shadow.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.44))
		shadow.draw_circle(Vector2.ZERO, radius * 0.72, Color(0.09, 0.07, 0.05, opacity * 0.28))
		shadow.draw_set_transform(Vector2.ZERO)

	func _draw_impact(t: float, strength: float, phase: int) -> void:
		if t < 0.0 or t >= 0.44:
			return
		var u := t / 0.44
		var fade := (1.0 - smoothstep(0.12, 1.0, u)) * strength
		var dust: Texture2D = DUST[clampi(int(u * 5.0), 0, 4)]
		var size := Vector2(55, 22) * extent * lerpf(0.65, 1.25, u)
		draw_texture_rect(dust, Rect2(-size * 0.5 + Vector2(0, -4), size), false, Color(dust_tint.r, dust_tint.g, dust_tint.b, fade * 0.58))
		# Broken elliptical shock front, projected onto the ground.
		if t < 0.19:
			var radius := (5.0 + t * 95.0) * extent
			for j in range(8 if quality == 2 else 4):
				var a := float(j) * TAU / (8.0 if quality == 2 else 4.0) + float(variant) * 0.17
				var p := Vector2(cos(a), sin(a) * 0.42) * radius
				var q := Vector2(cos(a + 0.35), sin(a + 0.35) * 0.42) * radius
				draw_line(p.round(), q.round(), Color(0.82, 0.66, 0.43, fade * (1.0 - t / 0.19) * 0.65), 1.0)
		for i in range(6 if quality == 2 else (2 if quality == 1 else 0)):
			var a := float(i) * 2.39996 + float(variant) + float(phase)
			var speed := 42.0 + float((i * 7 + variant) % 5) * 11.0
			var drift := Vector2(cos(a), sin(a) * 0.48) * t * speed * extent
			var h := maxf(0.0, (85.0 + float(i % 3) * 15.0) * t - 310.0 * t * t) * extent
			var pos := (drift - Vector2(0, h)).round()
			var tex: Texture2D = DEBRIS[i % DEBRIS.size()]
			var scale_factor := 0.65 + float(i % 3) * 0.15
			if quality > 0:
				draw_set_transform(drift.round(), 0.0, Vector2(1.0, 0.40))
				draw_circle(Vector2.ZERO, 2.0 * scale_factor, Color(0.10, 0.08, 0.06, fade * 0.20 / (1.0 + h * 0.08)))
			draw_set_transform(pos, a + t * (5.0 if i % 2 == 0 else -5.0), Vector2.ONE * scale_factor)
			draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, fade))
			draw_set_transform(Vector2.ZERO)
		# Suspended soil and short drifting dust trails.
		for i in range(7 if quality == 2 else (2 if quality == 1 else 0)):
			var a := float(i) * 2.39996 + float(variant) * 0.4
			var drift := Vector2(cos(a), sin(a) * 0.45) * (8.0 + u * 24.0) * extent
			var p := (drift - Vector2(0, sin(u * PI) * (5.0 + float(i % 4) * 3.0))).round()
			var c := soil.lightened(0.32)
			c.a = fade * 0.55
			draw_rect(Rect2(p, Vector2(2, 2)), c)
			if quality == 2 and i % 3 == 0:
				draw_line(p, p - drift.normalized() * 4.0, Color(c.r, c.g, c.b, c.a * 0.4), 1.0)

	func _draw_ground() -> void:
		if age < 0.0 or age >= LIFE:
			return
		if cinematic:
			_draw_pressure()
		var fade := 1.0 - smoothstep(BREAK_START, LIFE, age)
		var growth := smoothstep(0.0, RISE_START, age)
		var impact := smoothstep(RISE_START, RISE_END, age) * fade
		# Transparent, irregular contact mark: retains underlying map texture.
		var rim := PackedVector2Array()
		for i in range(12):
			var a := float(i) * TAU / 12.0
			var r := (12.0 + float((i*7+variant)%5)) * extent
			rim.append(Vector2(cos(a)*r,sin(a)*r*0.43).round())
		ground.draw_colored_polygon(rim, Color(soil.r * 0.48, soil.g * 0.48, soil.b * 0.48, impact * 0.22))
		for pts in fissures:
			for j in range(1, pts.size()):
				var part := clampf(growth * float(pts.size()-1) - float(j-1),0.0,1.0)
				if part <= 0.0:
					continue
				var a := pts[j-1]
				var b := a.lerp(pts[j],part).round()
				ground.draw_line(a+Vector2(0,1),b+Vector2(0,1),Color(surface_tint.r + 0.18, surface_tint.g + 0.18, surface_tint.b + 0.18, fade * 0.42 * growth),1.0)
				ground.draw_line(a,b,Color(soil.r * 0.40, soil.g * 0.40, soil.b * 0.40, fade * 0.90 * growth),2.0 if j == 1 else 1.0)
		# Settled debris remains on the ground until the pooled stone expires.
		var settled := smoothstep(BREAK_START, BREAK_END + 0.10, age) * fade
		for i in range(scattered.size()):
			var p := scattered[i].round()
			var tex: Texture2D = DEBRIS[(variant + i) % DEBRIS.size()]
			var size := tex.get_size() * (0.35 + float(i % 3) * 0.12)
			ground.draw_rect(Rect2(p + Vector2(0, 1), Vector2(3, 1)), Color(0.12, 0.10, 0.07, settled * 0.35))
			ground.draw_texture_rect(tex, Rect2(p - size * 0.5, size), false, Color(dust_tint.r, dust_tint.g, dust_tint.b, settled * 0.85))
		var t := age - RISE_START
		if t < 0.0:
			return
		for i in range(9 if quality == 2 else (4 if quality == 1 else 0)):
			var a := float(i)*2.39996 + float(variant)
			var drift := Vector2(cos(a),sin(a)*0.48)*minf(t,0.28)*(35.0+float(i%4)*12.0)*extent
			var h := maxf(0.0,60.0*t-220.0*t*t)*extent
			var p := (drift-Vector2(0,h)).round()
			var c := soil.lightened(float(i%3)*0.12)
			c.a = fade
			ground.draw_rect(Rect2(p,Vector2(2,2)),c)

	func _draw_surface_cracks() -> void:
		if age < RISE_END or age >= BREAK_END:
			return
		var f := smoothstep(BREAK_START - 0.22, BREAK_START, age) * (1.0 - smoothstep(BREAK_START, BREAK_END, age))
		# Short fissures confined to the central face of the stone.
		var p := Vector2(-3, -30)
		var q := Vector2(2, -25)
		stone.draw_line(p, p.lerp(q, f), Color(0.22, 0.15, 0.09, f * 0.8), 1.0)
		stone.draw_line(q, q.lerp(Vector2(-1, -20), f), Color(0.22, 0.15, 0.09, f * 0.7), 1.0)

	func _draw_break_fragments(t: float) -> void:
		if t < 0.0 or t >= LIFE - BREAK_START:
			return
		var count := 6 if quality == 2 else (2 if quality == 1 else 0)
		for i in range(count):
			var local_t := t - float(i % 4) * 0.045
			if local_t < 0.0:
				continue
			var a := float(i) * 2.39996 + float(variant) * 0.7 + wave_direction.angle() + collapse_side * 0.45
			var fragment_mass := 0.55 + float((i * 3 + variant) % 7) * 0.15
			var start_h := (12.0 + float(i % 4) * 6.0) * extent * height_factor
			var velocity := (35.0 + float(i % 3) * 12.0) / sqrt(fragment_mass)
			var gravity := 520.0
			var landing := (velocity + sqrt(velocity * velocity + 2.0 * gravity * start_h)) / gravity
			var h := maxf(0.0, start_h + velocity * local_t - gravity * local_t * local_t * 0.5)
			if local_t > landing:
				var bounce_t := local_t - landing
				h = maxf(0.0, (38.0 / fragment_mass) * bounce_t - gravity * bounce_t * bounce_t * 0.5)
			var travel := minf(local_t, landing) + maxf(0.0, local_t - landing) * 0.22
			var drift := Vector2(cos(a), sin(a) * 0.48) * travel * (36.0 + float(i % 4) * 9.0) * extent / sqrt(fragment_mass)
			drift += wave_direction * travel * 8.0 * collapse_side
			drift += wave_direction.orthogonal() * sin(local_t * 16.0) * minf(local_t, 0.2) * 5.0
			var fade := 1.0 - smoothstep(0.32, LIFE - BREAK_START, t)
			var size_factor := fragment_mass * (1.0 - smoothstep(0.2, 0.52, local_t) * 0.4)
			draw_set_transform(drift.round(), 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, 2.0 * size_factor, Color(0.1, 0.07, 0.04, fade * 0.25 / (1.0 + h * 0.07)))
			var tex: Texture2D = DEBRIS[(i + variant) % DEBRIS.size()]
			draw_set_transform((drift - Vector2(0, h)).round(), a + (minf(local_t, landing) + maxf(0.0, local_t - landing) * 0.15) * 7.0 / fragment_mass * (-1.0 if i % 2 == 0 else 1.0), Vector2.ONE * size_factor)
			draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, fade))
			draw_set_transform(Vector2.ZERO)
		var dust_fade := smoothstep(0.12, 0.28, t) * (1.0 - smoothstep(0.32, LIFE - BREAK_START, t))
		var dust_size := Vector2(53, 18) * extent * (0.8 + t)
		draw_texture_rect(DUST[clampi(int(t * 8.0), 0, 4)], Rect2(-dust_size * 0.5, dust_size), false, Color(dust_tint.r, dust_tint.g, dust_tint.b, dust_fade * 0.32))

	# Additional effects only on central stones; no new nodes or collision shapes.
	func _draw_pressure() -> void:
		var t := age - RISE_START
		if t < 0.0:
			var anticipation := sin(clampf(age / RISE_START, 0.0, 1.0) * PI)
			for i in range(4):
				var a := float(i) * TAU / 4.0 + float(variant)
				var p := Vector2(cos(a), sin(a) * 0.43) * extent * 12.0
				ground.draw_line(p.round(), (p * 0.55).round(), Color(soil.r, soil.g, soil.b, anticipation * 0.7), 2.0)
			return
		for ring in range(2 if quality == 2 else 1):
			var u := (t - float(ring) * 0.065) / 0.24
			if u < 0.0 or u >= 1.0:
				continue
			var radius := lerpf(9.0, 38.0, u) * extent
			var opacity := (1.0 - u) * 0.36
			for j in range(8 if quality == 2 else 4):
				var a := float(j) * TAU / (8.0 if quality == 2 else 4.0) + float(variant) * 0.13
				var p := Vector2(cos(a), sin(a) * 0.42) * radius
				var q := Vector2(cos(a + 0.48), sin(a + 0.48) * 0.42) * radius
				ground.draw_line(p.round(), q.round(), Color(soil.r, soil.g, soil.b, opacity), 2.0)
				ground.draw_line((p + Vector2(0, 1)).round(), (q + Vector2(0, 1)).round(), Color(dust_tint.r, dust_tint.g, dust_tint.b, opacity * 0.65), 1.0)

	func _draw_secondary_burst(t: float) -> void:
		if t < 0.0 or t >= 0.34:
			return
		var u := t / 0.34
		var fade := sin(u * PI) * (1.0 - u * 0.5)
		var side := wave_direction.orthogonal() * collapse_side
		var origin := (side * 9.0 - wave_direction * 5.0) * extent
		var tex: Texture2D = DUST[clampi(int(u * 5.0), 0, 4)]
		for layer in range(2 if quality == 2 else 1):
			var size := Vector2(32.0 + u * 20.0, 12.0 + float(layer) * 7.0) * extent
			var pos := origin + side * u * 9.0 - Vector2(0, float(layer) * 7.0 * sin(u * PI))
			draw_texture_rect(tex, Rect2((pos - size * 0.5).round(), size), false, Color(dust_tint.r, dust_tint.g, dust_tint.b, fade * 0.26))
		for i in range(4 if quality == 2 else 2):
			var a := float(i) * 2.39996 + float(variant)
			var drift := Vector2(cos(a), sin(a) * 0.45) * t * 62.0 * extent
			var h := maxf(0.0, 75.0 * t - 260.0 * t * t) * extent
			var chip: Texture2D = DEBRIS[(i + variant) % DEBRIS.size()]
			var size := chip.get_size() * 0.65
			draw_texture_rect(chip, Rect2((origin + drift - Vector2(0, h) - size * 0.5).round(), size), false, Color(1.0, 1.0, 1.0, fade))
