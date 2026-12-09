extends Node2D

const DEBRIS = [preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_01.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_02.png"), preload("res://combat/vfx/elements/earth/rock_wave_v2/pedrinha_03.png")]
var intercepted := false
var quality := 2
var age := 0.0
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
func _process(delta: float) -> void:
	age += delta
	if age >= 0.42:
		queue_free()
		return
	queue_redraw()
func _draw() -> void:
	var fade := 1.0 - smoothstep(0.08, 0.42, age)
	var count := (12 if intercepted else 7) if quality == 2 else 4
	var tint := Color(0.96, 0.83, 0.58, fade * 0.8)
	for i in range(count):
		var a := float(i) * TAU / float(count)
		var drift := Vector2(cos(a), sin(a) * 0.48) * age * (95.0 if intercepted else 65.0)
		var h := maxf(0.0, 95.0 * age - 270.0 * age * age)
		var pos := (drift - Vector2(0, h)).round()
		var tex: Texture2D = DEBRIS[i % DEBRIS.size()]
		draw_set_transform(pos, a + age * 7.0)
		draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
		if age < 0.13:
			draw_line(pos, pos + Vector2(cos(a), sin(a)) * 7.0, tint, 1.0)
