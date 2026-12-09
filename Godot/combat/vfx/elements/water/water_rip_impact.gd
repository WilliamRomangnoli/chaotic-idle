extends Node2D
const QUALITY = preload("res://combat/vfx/elements/water/water_quality.gd")
const ATLAS = preload("res://combat/vfx/elements/water/water_atlas.gd")
const SOUND = preload("res://combat/vfx/elements/water/audio/rip_splash.wav")
var age := 0.0
var ground: Node2D
func _ready() -> void:
	set_meta("water_rip_impact",true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 50
	ground = Node2D.new()
	ground.z_as_relative = false
	ground.z_index = -1
	ground.draw.connect(_draw_ground)
	add_child(ground)
	var audio := AudioStreamPlayer2D.new()
	audio.stream = SOUND
	audio.volume_db = -14.0
	add_child(audio)
	audio.play()
func _process(delta: float) -> void:
	age += delta
	if age >= 2.4:
		queue_free()
		return
	ground.queue_redraw()
	queue_redraw()
func _draw_ground() -> void:
	var fade := 1.0-smoothstep(1.0,2.4,age)
	ATLAS.paint(ground,"puddle",Vector2.ZERO,Vector2(106,53),clampf(age/2.4,0.0,1.0),Color(1,1,1,fade*0.72))
	if age < 0.85:
		ATLAS.paint(ground,"ripple",Vector2.ZERO,Vector2(120,60),age/0.85,Color(1,1,1,1.0-age/0.85))
func _draw() -> void:
	if age >= 0.85: return
	var t := age/0.85
	ATLAS.paint(self,"splash",Vector2(0,-22),Vector2(124,100),t,Color(1,1,1,1.0-smoothstep(0.65,1.0,t)))
	var count: int = [4, 6, 8][QUALITY.level()]
	for i in range(count):
		var a := TAU*float(i)/float(count)
		var p := Vector2(cos(a)*48.0,sin(a)*24.0)*t+Vector2(0,-36.0*sin(PI*t))
		ATLAS.paint(self,"droplets",p,Vector2(14,14),t,Color(1,1,1,1.0-t))
	ATLAS.paint(self,"mist",Vector2(0,-12),Vector2(78,52),t,Color(1,1,1,sin(PI*t)*0.45))
