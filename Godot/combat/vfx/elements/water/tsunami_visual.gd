extends Node2D
const ROOT = "res://combat/vfx/elements/water/library/tsunami/"
const BODY = [preload(ROOT + "curl_body_0.png"), preload(ROOT + "curl_body_1.png"), preload(ROOT + "curl_body_2.png"), preload(ROOT + "curl_body_3.png"), preload(ROOT + "curl_body_4.png"), preload(ROOT + "curl_body_5.png"), preload(ROOT + "curl_body_6.png"), preload(ROOT + "curl_body_7.png")]
const BASE = preload(ROOT + "tsunami_base.png")
const CREST = preload(ROOT + "tsunami_crest.png")
const SPLASH = preload(ROOT + "tsunami_side_splash.png")
const REFRACTION = preload("res://combat/vfx/elements/water/tsunami_refraction.gdshader")
var age := 0.0
var flow_phase := 0.0
var strength := 1.0
var active := true
var heading := Vector2.RIGHT
var spray: Array[Dictionary] = []
var emission := 0.0
var low := OS.has_feature("web") or OS.has_feature("mobile")
var heat: ColorRect
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not low:
		heat = ColorRect.new()
		heat.size = Vector2(148, 48)
		heat.position = Vector2(-74,-24)
		heat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heat.show_behind_parent = true
		var mat := ShaderMaterial.new()
		mat.shader = REFRACTION
		heat.material = mat
		add_child(heat)
func _process(delta: float) -> void:
	if not active:
		spray.clear()
		if is_instance_valid(heat): heat.hide()
		return
	if is_instance_valid(heat): heat.show()
	age += delta
	flow_phase += delta * 8.0
	emission += delta
	if active and emission >= (0.075 if low else 0.04):
		emission = 0.0
		if spray.size() < (18 if low else 36):
			var side := -1.0 if randf() < 0.5 else 1.0
			var p := heading.orthogonal()*side*randf_range(46.0,76.0)
			spray.append({"p":p,"v":heading*randf_range(12.0,45.0)+heading.orthogonal()*side*randf_range(22.0,46.0),"t":0.0,"life":randf_range(0.28,0.48)})
	for i in range(spray.size()-1,-1,-1):
		var s: Dictionary = spray[i]
		s.t += delta
		if s.t >= s.life:
			spray.remove_at(i)
		else:
			s.p += s.v*delta
	queue_redraw()
func paint(tex: Texture2D, frame: int, offset: Vector2, scale_px: float, tint: Color = Color.WHITE) -> void:
	var src := Rect2(Vector2((frame%8)*256, floori(float(frame)/8.0)*256),Vector2(256,256))
	var flip := 1.0
	var size := Vector2.ONE*scale_px
	var dest := Rect2(offset-Vector2(0.5,236.0/256.0)*size,size)
	if flip < 0.0:
		draw_set_transform(Vector2.ZERO,0.0,Vector2(-1,1))
		dest.position.x = -offset.x-size.x*0.5
	draw_texture_rect_region(tex,dest,src,tint)
	draw_set_transform(Vector2.ZERO)
func _draw() -> void:
	if not active: return
	var f := floori(age*24.0)%24
	var layer := f%16
	draw_set_transform(Vector2.ZERO,0.0,Vector2(1,0.30))
	draw_circle(Vector2.ZERO,68.0*strength,Color(0.02,0.06,0.12,0.18))
	draw_set_transform(Vector2.ZERO)
	var lateral := heading.orthogonal()
	# Project lateral spacing onto the ground, without stretching the crest vertically.
	lateral.y *= 0.55
	var spread := lateral * 23.0 * strength
	paint(BASE,layer,-heading*9.0-spread+Vector2(0,4),174.0*strength,Color(0.70,0.87,0.96,0.52))
	paint(BASE,(layer+5)%16,-heading*9.0+spread+Vector2(0,4),174.0*strength,Color(0.70,0.87,0.96,0.52))
	paint(BASE,(layer+9)%16,-heading*25.0+Vector2(0,5),145.0*strength,Color(0.66,0.83,0.93,0.30))
	var direction_index := posmod(roundi(heading.angle() / (PI / 4.0)), 8)
	# Draw the farther crest first, then the nearer crest. Phase offsets
	# keep the joined front from moving as a rigid duplicated sprite.
	var far := spread if spread.y < 0.0 else -spread
	var near := -far
	paint(BODY[direction_index],(f+3)%24,far-heading*5.0,190.0*strength,Color(0.78,0.90,0.98,0.90))
	paint(BODY[direction_index],f,near,190.0*strength,Color(0.92,0.97,1.0,1.0))
	for s in spray:
		var t: float = s.t/s.life
		var p: Vector2 = s.p
		p.y -= sin(t*PI)*24.0
		paint(SPLASH,mini(15,floori(t*16.0)),p,28.0,Color(1,1,1,(1.0-t)*0.65))
