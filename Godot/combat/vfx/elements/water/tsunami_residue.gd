extends Node2D
const TRAIL = preload("res://combat/vfx/elements/water/library/tsunami/tsunami_trail.png")
const ROOT = "res://combat/vfx/elements/water/library/tsunami/"
const COLLAPSE = [preload(ROOT + "curl_collapse_0.png"), preload(ROOT + "curl_collapse_1.png"), preload(ROOT + "curl_collapse_2.png"), preload(ROOT + "curl_collapse_3.png"), preload(ROOT + "curl_collapse_4.png"), preload(ROOT + "curl_collapse_5.png"), preload(ROOT + "curl_collapse_6.png"), preload(ROOT + "curl_collapse_7.png")]
const SOUND = preload("res://combat/vfx/elements/water/audio/rip_splash.wav")
var collapse := false
var heading := Vector2.RIGHT
var age := 0.0
func _ready() -> void:
	add_to_group("tsunami_residue")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = 2 if collapse else -1
	if collapse:
		var audio := AudioStreamPlayer2D.new()
		audio.stream = SOUND
		audio.volume_db = -14.0
		add_child(audio)
		audio.play()
func _process(delta: float) -> void:
	age += delta
	if age >= (1.0 if collapse else 0.85):
		queue_free()
		return
	queue_redraw()
func _draw() -> void:
	var t := clampf(age/(1.0 if collapse else 0.85),0.0,1.0)
	var f := mini(23,floori(t*24.0))
	var size := Vector2.ONE*(190.0 if collapse else 115.0)
	var src := Rect2((f%8)*256,floori(float(f)/8.0)*256,256,256)
	var anchor := Vector2(0.5,236.0/256.0)*size
	var lateral := heading.orthogonal()
	lateral.y *= 0.55
	var spread := lateral * (23.0 if collapse else 13.0)
	var fade := 1.0-smoothstep(0.25,1.0,t)
	if collapse:
		var tex: Texture2D = COLLAPSE[posmod(roundi(heading.angle() / (PI / 4.0)), 8)]
		var far := spread if spread.y < 0.0 else -spread
		draw_texture_rect_region(tex,Rect2(far-heading*5.0-anchor,size),src,Color(0.78,0.90,0.98,fade*0.90))
		draw_texture_rect_region(tex,Rect2(-far-anchor,size),src,Color(0.92,0.97,1.0,fade))
	else:
		if heading.x < 0.0:
			draw_set_transform(Vector2.ZERO,0.0,Vector2(-1,1))
			spread.x *= -1.0
		for side in [-1.0,1.0]:
			draw_texture_rect_region(TRAIL,Rect2(spread*float(side)-anchor,size),src,Color(0.57,0.76,0.87,fade*0.32))
		draw_set_transform(Vector2.ZERO)
