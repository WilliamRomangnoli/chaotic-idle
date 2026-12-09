extends Node2D
## Cosmetic only. The combat executor remains authoritative.
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const VFX = preload("res://combat/effects/elemental_vfx.gd")
var direction := Vector2.RIGHT
var travel_range := 420.0
var speed := 320.0
var target: Node2D
var complete := false
var age := 0.0
var impact_age := -1.0
var trail_timer := 0.0
var sprite: Sprite2D
var head: Node2D
var trail: CPUParticles2D
func _ready() -> void:
	head = Node2D.new()
	head.position = direction * 30.0
	add_child(head)
	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/attacks/sludge_gush_vfx.png")
	sprite.hframes = 8
	sprite.vframes = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.rotation = direction.angle() - deg_to_rad(135.0)
	# Bright projectile tip in the source is lower-left.
	sprite.position = Vector2(20, -20).rotated(sprite.rotation)
	sprite.scale = Vector2.ONE * 0.85
	head.add_child(sprite)
	VFX.burst(head, direction, 12, 0.24, Color(0.65, 1, 0.12, 0.8), Vector2(10, 35), Vector2(1, 3), 180.0, Vector2.ZERO, true)
func _process(delta: float) -> void:
	age += delta
	if impact_age >= 0.0:
		impact_age += delta
		sprite.frame = mini(15, 8 + int(impact_age * 24.0))
		sprite.modulate.a = clampf(1.0 - impact_age / 0.42, 0.0, 1.0)
		queue_redraw()
		if impact_age >= 0.7: complete = true
		return
	if age < PARAMS.PROJECTILE_DELAY:
		sprite.frame = mini(5, int(age * 24.0))
		return
	var d := minf(travel_range, (age - PARAMS.PROJECTILE_DELAY) * speed)
	head.position = direction * (30.0 + d)
	sprite.frame = 5 + int(age * 24.0) % 4
	trail_timer += delta
	if trail_timer >= 0.055:
		trail_timer = 0.0
		var p := VFX.burst(self, -direction, 5, 0.30, Color(0.42, 0.76, 0.08, 0.8), Vector2(18, 65), Vector2(1, 4), 45.0, Vector2.ZERO)
		p.position = head.position - direction * 15.0
		var glow := VFX.burst(self, -direction, 3, 0.22, Color(0.65, 1.0, 0.18, 0.75), Vector2(10, 45), Vector2(1, 2), 35.0, Vector2.ZERO, true)
		glow.position = p.position
	if d >= travel_range or (is_instance_valid(target) and target.global_position.distance_to(head.global_position) <= PARAMS.PROJECTILE_HIT_RADIUS):
		_impact()
func _impact() -> void:
	impact_age = 0.0
	VFX.burst(head, direction, 30, 0.45, Color(0.42, 0.72, 0.06, 0.9), Vector2(35, 125), Vector2(2, 5), 180.0, Vector2(0, 80))
	VFX.burst(head, Vector2.UP, 18, 0.60, Color(0.30, 0.43, 0.12, 0.38), Vector2(12, 48), Vector2(4, 9), 100.0, Vector2(0, -15))
	VFX.burst(head, direction, 14, 0.28, Color(0.75, 1, 0.2, 0.85), Vector2(25, 100), Vector2(1, 3), 180.0, Vector2.ZERO, true)
func _draw() -> void:
	if impact_age < 0.0: return
	var u := clampf(impact_age / 0.65, 0.0, 1.0)
	draw_set_transform(head.position, 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 12.0 + 19.0 * u, Color(0.25, 0.39, 0.04, 0.32 * (1.0-u)))
	draw_arc(Vector2.ZERO, 8.0 + 34.0 * u, 0.0, TAU, 32, Color(0.65, 1.0, 0.15, 0.65 * (1.0-u)), 2.0, true)
