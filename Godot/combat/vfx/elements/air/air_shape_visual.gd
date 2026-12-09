extends Node2D
const Atlas = preload("res://combat/vfx/elements/air/air_atlas.gd")
var kind: String = "gust"
var duration: float = 0.8
var direction: Vector2 = Vector2.RIGHT
var distance: float = 120.0
var tint: Color = Color.WHITE
var age: float = 0.0
var sprite: Sprite2D
var key: String
func _ready() -> void:
	var keys := {"gust":"air_trail", "blade":"air_spiral", "shockwave":"air_impact", "aura":"air_tornado_base", "burst":"air_turbulence"}
	key = keys.get(kind,"air_trail")
	sprite = Atlas.sprite_for(key)
	add_child(sprite)
	sprite.modulate = tint
	if kind in ["gust","blade"]:
		rotation = direction.angle()
		sprite.position = Vector2(-128,-128)
		sprite.scale = Vector2(1.0,0.45) if kind == "gust" else Vector2(0.7,0.28)
		sprite.position *= sprite.scale
func _process(delta: float) -> void:
	age += delta
	var t := clampf(age/maxf(duration,0.01),0.0,1.0)
	if t >= 1.0:
		queue_free()
		return
	var count: int = Atlas.FRAMES[key]
	sprite.frame = posmod(int(age*24.0),count) if kind == "aura" else mini(int(t*count),count-1)
	if kind in ["gust","blade"]:
		sprite.position = Vector2(-128,-128)*sprite.scale + Vector2(distance*t,0)
	elif kind in ["shockwave","burst"]:
		scale = Vector2.ONE * lerpf(0.35,1.25,t)
	sprite.modulate.a = tint.a * (1.0-smoothstep(0.65,1.0,t))
