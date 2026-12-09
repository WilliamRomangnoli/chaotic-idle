extends Node2D

var kind := 0
var target: Node2D
var launch := Vector2.ZERO
const PULSE_RANGE := 240.0
var damage: float = 0.0
# Shared by all seven projectiles of a single cast.
var hit_targets: Dictionary = {}
var direction := Vector2.RIGHT
var sprite: Sprite2D
var elapsed := 0.0
var phase := 0
var traveled := 0.0
var texture: Texture2D
const SHEETS := [preload("res://assets/attacks/ektoplasm_legacy.png"), preload("res://assets/attacks/skeletal_strike_legacy.png"), preload("res://assets/attacks/power_pulse_legacy.png")]

func _ready() -> void:
	direction = direction.normalized()
	launch = position-direction*30.0
	texture = SHEETS[kind]
	sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.hframes = 4
	sprite.vframes = 5
	sprite.scale = Vector2.ONE * 0.65
	sprite.position.y = -35.0
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	if kind == 1:
		position += direction * 150.0

func _process(delta: float) -> void:
	elapsed += delta
	if phase == 0:
		sprite.frame = mini(int(elapsed * 16.0), 3)
		if elapsed >= 0.25:
			elapsed = 0.0
			phase = 1
	elif phase == 1:
		if kind == 1:
			sprite.frame = 4 + mini(int(elapsed * 14.0), 7)
			if elapsed >= 0.57:
				_impact()
		else:
			sprite.rotation = direction.angle()
			sprite.frame = 8 if kind == 2 else 4 + int(elapsed * 18.0) % 4
			var max_range := PULSE_RANGE if kind == 2 else 420.0
			var step := minf((330.0 if kind == 2 else 240.0) * delta, max_range - traveled)
			position += direction * step
			traveled += step
			if kind == 0 and is_instance_valid(target):
				var turn := clampf(direction.angle_to(target.position-launch),-PI/3.0,PI/3.0)
				position=launch+direction.rotated(turn*minf(1.0,traveled/160.0))*(30.0+traveled)
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy is Node2D and enemy.global_position.distance_to(global_position) < 42.0:
					_impact()
					return
			if traveled >= max_range:
				_impact()
	else:
		sprite.frame = 12 + mini(int(elapsed * 18.0), 7)
		if elapsed >= 8.0 / 18.0:
			queue_free()

func _impact() -> void:
	phase = 2
	elapsed = 0.0
	sprite.rotation = 0.0
	sprite.frame = 12
	var radius: float = [55.0, 85.0, 42.0][kind]
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D and enemy.global_position.distance_to(global_position) <= radius and damage > 0.0 and enemy.has_method("take_damage"):
			if hit_targets.has(enemy.get_instance_id()):
				continue
			hit_targets[enemy.get_instance_id()] = true
			enemy.call("take_damage", damage)
