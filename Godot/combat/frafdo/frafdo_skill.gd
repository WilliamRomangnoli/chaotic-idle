extends Node2D

var kind := 0
var direction := Vector2.RIGHT
var sprite: Sprite2D
var elapsed := 0.0
var phase := 0
var traveled := 0.0
var texture: Texture2D
const SHEETS := [preload("res://combat/frafdo/frafdo_skill1.png"), preload("res://combat/frafdo/frafdo_skill2.png"), preload("res://combat/frafdo/frafdo_skill3.png")]

func _ready() -> void:
	direction = direction.normalized()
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
			sprite.frame = (8 if kind == 2 else 4) + int(elapsed * 18.0) % 4
			var step := minf(440.0 * delta, 320.0 - traveled)
			position += direction * step
			traveled += step
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy is Node2D and enemy.global_position.distance_to(global_position) < 42.0:
					_impact()
					return
			if traveled >= 320.0:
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
	var damage: float = [20.0, 30.0, 40.0][kind]
	var radius: float = [55.0, 85.0, 90.0][kind]
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D and enemy.global_position.distance_to(global_position) <= radius and enemy.has_method("take_damage"):
			enemy.call("take_damage", damage)
