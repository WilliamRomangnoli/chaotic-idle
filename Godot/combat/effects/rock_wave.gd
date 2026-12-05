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

func _update_shake(delta: float) -> void:
	if _shake_applied != Vector2.ZERO:
		_clear_shake()
	_shake_age += delta
	if not bool(ProjectSettings.get_setting("chaotic/vfx/rock_wave_camera_shake", false)) or _shake_age >= 0.18:
		return
	_shake_camera = get_viewport().get_camera_2d()
	if not is_instance_valid(_shake_camera):
		return
	if _shake_camera.global_position.distance_to(global_position) > 280.0:
		return
	var strength := 1.4 * (1.0 - _shake_age / 0.18)
	_shake_applied = Vector2(sin(_shake_age * 105.0), cos(_shake_age * 83.0)) * strength
	_shake_camera.offset += _shake_applied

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
	if _t >= PARAMS.ROCK_FIRST_PULSE + (PARAMS.ROCK_PULSE_COUNT - 1) * PARAMS.ROCK_PULSE_INTERVAL + 15.5:
		queue_free()

func _spawn_burst(_center: Vector2, pulse: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8200 + pulse
	var count := 2
	for i in range(count):
		var forward := (float(pulse) + (0.28 if i == 0 else 0.72)) * PARAMS.ROCK_PULSE_SPACING
		# Preserve random sequence from the approved single-line variant.
		rng.randf_range(0.18, 0.88)
		rng.randf_range(-0.10, 0.10)
		var rock := RockCluster.new()
		rock.position = direction * (forward - 40.0)
		rock.size_factor = lerpf(0.65, 1.5, forward / PARAMS.ROCK_RANGE) * rng.randf_range(0.8, 1.2) * 0.85
		rock.phase = rng.randf_range(0.0, 6.28)
		rock.quality = _quality
		rock.front_flash = true
		rock.age = -0.035 * (sin(rock.phase) + 1.0) * 0.5
		rock.emit_light = _quality == 2 and i == floori(float(count) / 2.0) and pulse % 2 == 0
		add_child(rock)

class RockCluster extends Node2D:
	const STONES = preload("res://combat/vfx/earth/rock_formations.png")
	const EXPLOSION = preload("res://combat/vfx/earth/explosions/impact_atlas.png")
	const DUST = preload("res://combat/vfx/earth/dust/dust_atlas.png")
	const CRACKS = preload("res://combat/vfx/earth/ground_cracks.png")
	static var _atlas_cache: Dictionary = {}
	var quality := 2
	var _redraw_age := 1.0
	var age := 0.0
	var size_factor := 1.0
	var phase := 0.0
	var front_flash := false
	var emit_light := false
	var _impact_light: PointLight2D
	const LIGHT_TEXTURE = preload("res://combat/vfx/elements/earth/impact_light.png")
	var _stone: Sprite2D
	var _stone_material: ShaderMaterial
	const DISSOLVE = preload("res://combat/vfx/elements/earth/shaders/rock_dissolve.gdshader")

	func _ready() -> void:
		var category := 0 if size_factor < 0.70 else (1 if size_factor < 1.02 else 2)
		var variant := category * 3 + posmod(int(phase * 100.0), 3)
		if not _atlas_cache.has(variant):
			var tex := AtlasTexture.new()
			tex.atlas = STONES
			tex.region = Rect2(variant * 124, 0, 124, 124)
			tex.filter_clip = true
			_atlas_cache[variant] = tex
		_stone = Sprite2D.new()
		_stone.texture = _atlas_cache[variant] as AtlasTexture
		_stone.centered = false
		_stone.offset = Vector2(-62, -92)
		_stone_material = ShaderMaterial.new()
		_stone_material.shader = DISSOLVE
		_stone_material.set_shader_parameter("seed", phase)
		_stone.material = _stone_material
		_stone.visible = false
		_stone.modulate = Color(1.0, 0.96, 0.89).lerp(Color(0.76, 0.72, 0.66), (sin(phase) + 1.0) * 0.5)
		add_child(_stone)
		var foreground := Node2D.new()
		foreground.draw.connect(_draw_foreground.bind(foreground))
		add_child(foreground)
		_foreground = foreground
		if emit_light:
			_impact_light = PointLight2D.new()
			_impact_light.texture = LIGHT_TEXTURE
			_impact_light.color = Color(1.0, 0.65, 0.30)
			_impact_light.texture_scale = 0.85 * size_factor
			_impact_light.energy = 0.0
			_impact_light.shadow_enabled = false
			add_child(_impact_light)

	var _foreground: Node2D

	func _process(delta: float) -> void:
		age += delta
		if age < 0.0:
			return
		if age >= 15.45:
			queue_free()
			return
		var rise := smoothstep(0.08, 0.20, age)
		var crumble := smoothstep(15.0, 15.45, age)
		var w := 66.0 * size_factor / 124.0
		_stone.visible = rise > 0.01 and crumble < 1.0
		_stone.scale = Vector2(w, maxf(0.001, w * rise * (1.0 + 0.30 * sin(PI * rise)) * (1.0 - crumble * 0.35)))
		if is_instance_valid(_impact_light):
			var flash := smoothstep(0.08, 0.14, age) * (1.0 - smoothstep(0.14, 0.24, age))
			_impact_light.energy = 0.72 * flash
			_impact_light.enabled = flash > 0.001
		if _stone.visible:
			_stone_material.set_shader_parameter("progress", crumble)
		_redraw_age += delta
		var redraw_interval := 0.0 if quality == 2 else (1.0 / 30.0 if quality == 1 else 1.0 / 20.0)
		if _redraw_age >= redraw_interval:
			_redraw_age = 0.0
			queue_redraw()
			_foreground.queue_redraw()

	func _draw() -> void:
		if age < 0.0:
			return
		var fade := 1.0 - smoothstep(0.55, 0.98, age)
		var rise := smoothstep(0.08, 0.20, age)
		var crumble := smoothstep(15.0, 15.45, age)
		var s := size_factor
		# Contact shadow and fissures precede the eruption.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.43))
		draw_circle(Vector2.ZERO, 25.0 * s, Color(0.13, 0.10, 0.07, (0.22 + 0.15 * rise) * fade * (1.0 - crumble) * smoothstep(0.0, 0.12, age)))
		draw_set_transform(Vector2.ZERO)
		var crack_size := 74.0 * s * lerpf(0.65, 1.0, smoothstep(0.0, 0.14, age))
		var crack_variant := posmod(int(phase * 100.0), 6)
		draw_texture_rect_region(CRACKS, Rect2(Vector2(-0.5, -46.0 / 62.0) * crack_size, Vector2.ONE * crack_size), Rect2(crack_variant * 124, 0, 124, 124), Color(1, 1, 1, fade * smoothstep(0.0, 0.10, age)))
		_draw_effect(DUST, age - 0.08, 0.58, 100.0 * s, null, 1.55)
		var w := 66.0 * s
		if crumble > 0.0:
			var rubble := 9 + posmod(int(phase * 100.0), 3)
			draw_texture_rect_region(STONES, Rect2(Vector2(-w * 0.5, -w * 46.0 / 62.0), Vector2.ONE * w), Rect2(rubble * 124, 0, 124, 124), Color(1, 1, 1, fade * crumble * (1.0 - smoothstep(0.43, 0.62, age))))
	func _draw_foreground(layer: Node2D) -> void:
		var s := size_factor
		# Ballistic debris: ground-plane motion, height, rotation and contact shadow.
		for burst_index in range(2):
			var t := age - (0.12 if burst_index == 0 else 0.30)
			if t <= 0.0 or t >= 0.62:
				continue
			for i in range(8 if quality == 2 else (5 if quality == 1 else 3)):
				var a := phase + float(i) * 2.39996 + float(burst_index)
				var speed := 32.0 + float(i % 4) * 12.0
				var drift := Vector2(cos(a), sin(a) * 0.5) * t * speed * s
				var height := maxf(0.0, (65.0 + float(i % 3) * 12.0) * t - 150.0 * t * t) * s
				var pos := (drift - Vector2(0, height)).round()
				var r := (2.0 + float(i % 3)) * s
				var alpha := 1.0 - smoothstep(0.36, 0.62, t)
				layer.draw_set_transform(drift.round(), 0.0, Vector2(1.0, 0.45))
				if quality > 0:
					layer.draw_circle(Vector2.ZERO, r * 0.7, Color(0.12, 0.09, 0.06, alpha * 0.24))
				layer.draw_set_transform(pos, a + t * (3.0 + float(i % 3)))
				layer.draw_colored_polygon(PackedVector2Array([Vector2(-r, 0), Vector2(-r * 0.4, -r), Vector2(r * 0.7, -r * 0.6), Vector2(r, r * 0.5), Vector2(0, r)]), Color(0.59, 0.51, 0.41, alpha))
				layer.draw_line(Vector2(-r * 0.4, -r), Vector2(r * 0.7, -r * 0.6), Color(0.78, 0.69, 0.54, alpha), 1.0)
		layer.draw_set_transform(Vector2.ZERO)
		_draw_effect(DUST, age - 0.30, 0.64, 108.0 * s, layer, 1.65)
		if front_flash:
			_draw_effect(EXPLOSION, age - 0.08, 0.22, 112.0 * s, layer)

	func _draw_effect(atlas: Texture2D, elapsed: float, duration: float, extent: float, layer: Node2D = null, spread: float = 1.0) -> void:
		if elapsed < 0.0 or elapsed >= duration:
			return
		var frame := clampi(int(elapsed / duration * 16.0), 0, 15)
		var source := Rect2((frame % 4) * 124, floori(float(frame) / 4.0) * 124, 124, 124)
		var dest := Rect2(Vector2(-0.5 * spread, -46.0 / 62.0) * extent, Vector2(spread, 1.0) * extent)
		if layer == null:
			draw_texture_rect_region(atlas, dest, source)
		else:
			layer.draw_texture_rect_region(atlas, dest, source)
