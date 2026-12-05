class_name RockWave
extends Node2D

signal hit(target: Node)
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const IMPACT_SHEET = preload("res://assets/attacks/rock_wave_depth_sheet.png")
const FPS := 12.0
var damage: float = 0.0
var direction := Vector2.RIGHT
var _t := 0.0
var _wave := 0
var _hit_targets: Dictionary = {}

func _ready() -> void:
	direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Visuals remain children of the cast so interception cancels them.

func _process(delta: float) -> void:
	_t += delta
	while _wave < PARAMS.ROCK_PULSE_COUNT and _t >= PARAMS.ROCK_FIRST_PULSE + _wave * PARAMS.ROCK_PULSE_INTERVAL:
		# The caller already offsets the cast by 40 px. Keep existing hit geometry.
		var center := direction * ((_wave + 0.5) * PARAMS.ROCK_PULSE_SPACING - 40.0)
		_spawn_burst(center, _wave)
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
	if _t >= PARAMS.ROCK_FIRST_PULSE + (PARAMS.ROCK_PULSE_COUNT - 1) * PARAMS.ROCK_PULSE_INTERVAL + 16.0 / FPS:
		queue_free()

func _spawn_burst(_center: Vector2, pulse: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8200 + pulse
	var side := direction.orthogonal()
	var count := 2 + pulse * 2
	for i in range(count):
		var forward := (float(pulse) + rng.randf_range(0.18, 0.88)) * PARAMS.ROCK_PULSE_SPACING
		var width := forward * tan(deg_to_rad(PARAMS.ROCK_HALF_ANGLE))
		var lateral := lerpf(-0.88, 0.88, (float(i) + 0.5) / float(count)) * width
		var rock := RockCluster.new()
		rock.position = direction * (forward - 40.0) + side * lateral
		rock.size_factor = lerpf(0.65, 1.5, forward / PARAMS.ROCK_RANGE) * rng.randf_range(0.8, 1.2)
		rock.phase = rng.randf_range(0.0, 6.28)
		add_child(rock)
	# One authored sprite only, as a central accent, not repeated per band.
	if pulse == 2:
		var art := Sprite2D.new()
		art.texture = IMPACT_SHEET
		art.hframes = 4
		art.vframes = 4
		art.position = direction * (PARAMS.ROCK_RANGE * 0.56 - 40.0)
		art.scale = Vector2.ONE * 0.68
		art.offset = Vector2(0, -55)
		art.flip_h = direction.x < 0.0
		add_child(art)
		var anim := create_tween()
		anim.tween_method(func(value: float) -> void: art.frame = clampi(int(value), 0, 15), 0.0, 15.99, 16.0 / FPS)
		anim.tween_callback(art.queue_free)

class RockCluster extends Node2D:
	var age := 0.0
	var size_factor := 1.0
	var phase := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age >= 1.30:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var fade := 1.0 - smoothstep(0.85, 1.30, age)
		var rise := smoothstep(0.04, 0.23, age) * (1.0 - smoothstep(0.65, 1.12, age))
		var s := size_factor
		# Ground shadow and branching fissures remain fixed in world space.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.43))
		draw_circle(Vector2.ZERO, 25.0 * s, Color(0.13, 0.10, 0.07, 0.32 * fade))
		draw_set_transform(Vector2.ZERO)
		for i in range(5):
			var a := phase + float(i) * TAU / 5.0
			var v := Vector2(cos(a), sin(a) * 0.55) * 23.0 * s
			draw_polyline(PackedVector2Array([Vector2.ZERO, v * 0.5 + Vector2(3, -2), v, v * 1.25 + Vector2(-3, 4)]), Color(0.16, 0.12, 0.09, fade * 0.8), 2.0)
		# Three independent faceted stones; vertical axis never rotates with aim.
		for i in range(3):
			var base := Vector2(float(i - 1) * 13.0, float(i % 2) * 7.0) * s
			var h := (31.0 + 15.0 * sin(phase + float(i) * 2.1)) * s * rise
			if h < 1.0:
				continue
			var a := base + Vector2(-9, 1) * s
			var b := base + Vector2(-3.0 * s, -h)
			var c := base + Vector2(10, 1) * s
			var d := base + Vector2(2, 5) * s
			draw_colored_polygon(PackedVector2Array([a,b,c,d]), Color(0.36,0.30,0.24,fade))
			draw_colored_polygon(PackedVector2Array([a,b,d]), Color(0.65,0.57,0.46,fade))
			draw_colored_polygon(PackedVector2Array([b,c,d]), Color(0.43,0.36,0.29,fade))
			draw_polyline(PackedVector2Array([a,b,c,d,a]), Color(0.22,0.18,0.14,fade), 1.5)
		# Restrained dust and ballistic debris.
		for i in range(4):
			var a := phase + float(i) * 2.39996
			var drift := Vector2(cos(a), sin(a) * 0.5) * age * 38.0 * s
			var dust_alpha := sin(PI * clampf(age / 1.25, 0.0, 1.0)) * 0.22
			draw_circle(drift, (5.0 + age * 9.0) * s, Color(0.65,0.59,0.48,dust_alpha))
			var t := maxf(0.0, age - 0.10)
			var height := maxf(0.0, 95.0 * t - 180.0 * t * t) * s
			if height > 0.0:
				var pos := drift - Vector2(0, height)
				var r := 3.0 * s
				draw_colored_polygon(PackedVector2Array([pos+Vector2(-r,0),pos+Vector2(0,-r),pos+Vector2(r,0),pos+Vector2(0,r)]), Color(0.59,0.51,0.41,fade))
