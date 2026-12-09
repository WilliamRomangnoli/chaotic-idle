extends Node2D
## Cosmetic endpoint dissipate; never applies damage or confirms a hit.
const VFX = preload("res://combat/vfx/vfx_manager.gd")
var age := 0.0
var lamp: PointLight2D
func _ready() -> void:
	z_index = 50
	VFX.elemental_burst(self, Vector2.ZERO, Vector2.UP, "neutral", 4.0, 12)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		lamp = VFX.light(self, Color(0.35,0.75,1.0), 0.7)
func _process(delta: float) -> void:
	age += delta
	if is_instance_valid(lamp):
		lamp.energy = 0.65 * maxf(0.0, 1.0-age/0.25)
	if age >= 0.65:
		queue_free()
	queue_redraw()
func _draw() -> void:
	var t := clampf(age/0.35,0.0,1.0)
	var alpha := (1.0-t)*0.65
	draw_set_transform(Vector2.ZERO,0.0,Vector2(1.0,0.5))
	draw_arc(Vector2.ZERO, 5.0+30.0*t,0.0,TAU,32,Color(0.55,0.85,1.0,alpha),2.0)
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(0,-5), 10.0*(1.0-t),Color(0.8,0.95,1.0,alpha))
