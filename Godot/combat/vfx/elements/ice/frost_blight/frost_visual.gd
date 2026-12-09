extends Node2D
const CAST = preload("res://combat/vfx/elements/ice/frost_blight/cast.png")
const SEED = preload("res://combat/vfx/elements/ice/frost_blight/seed.png")
const VORTEX = preload("res://combat/vfx/elements/ice/frost_blight/vortex.png")
const RING = preload("res://combat/vfx/elements/ice/frost_blight/ring.png")
const BURST = preload("res://combat/vfx/elements/ice/frost_blight/burst.png")
const CRYSTALS = preload("res://combat/vfx/elements/ice/frost_blight/crystals.png")
const SHARDS = preload("res://combat/vfx/elements/ice/frost_blight/shards.png")
var heading := Vector2.RIGHT
var age := 0.0
var complete := false
var confirmed := false
var impact_at := Vector2.ZERO
var impact_age := 0.0
func tip() -> Vector2:
	return heading*(30.0+320.0*clampf((age-0.4)/0.9,0.0,1.0))
func confirm_hit(at: Vector2) -> void:
	if confirmed: return
	confirmed = true
	impact_at = at
	impact_age = 0.0
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _process(delta: float) -> void:
	if confirmed:
		impact_age += delta
		complete = impact_age >= 0.65
	else:
		age += delta
		complete = age >= 1.55
	queue_redraw()
func _draw() -> void:
	if confirmed:
		var f := clampf(impact_age/0.65,0.0,1.0)
		var opacity := 1.0-f
		_stamp(BURST,impact_at+Vector2.UP*20.0,Vector2.ONE*(65.0+55.0*f),0.0,opacity)
		_stamp(CRYSTALS,impact_at+Vector2.UP*12.0,Vector2(78,65),0.0,opacity)
		for i in range(24):
			var a := float(i)*2.399
			var ground := impact_at+Vector2(cos(a),sin(a)*0.55)*(12.0+70.0*f)
			var height := sin(f*PI)*(15.0+float(i%5)*7.0)
			draw_circle(ground,2.0,Color(0.03,0.15,0.22,opacity*0.25))
			var pos := ground+Vector2.UP*height
			_stamp(SHARDS,pos,Vector2.ONE*(12.0+float(i%3)*3.0),a+f*2.0,opacity)
		return
	var u := clampf((age-0.4)/0.9,0.0,1.0)
	var fade := 1.0-clampf((age-1.3)/0.25,0.0,1.0)
	var side := heading.orthogonal()
	var center := heading*(30.0+320.0*u)
	var grow := clampf(age/0.4,0.0,1.0)
	if age < 0.4:
		center = heading*30.0
	var length := minf(145.0, 320.0*u+12.0)*grow
	var radius := (8.0+34.5*grow)
	var shadow := PackedVector2Array()
	for i in range(32):
		var a := TAU*float(i)/32.0
		shadow.append(center-heading*length*0.5+heading*cos(a)*(length*0.5+12.0)+side*sin(a)*radius*0.65)
	draw_colored_polygon(shadow,Color(0.02,0.13,0.22,0.23*fade))
	if age < 0.4:
		_stamp(CAST, center, Vector2(65, 42)*grow, 0.0, fade)
		_stamp(SEED, center+Vector2.UP*22.0*grow, Vector2.ONE*48.0*grow, age*8.0, fade)
	else:
		var count := maxi(1, int(ceil(length/24.0)))
		for j in range(count+1):
			var f := float(j)/float(count)
			var p := center-heading*length*(1.0-f)+Vector2.UP*22.0
			var sz := (68.0+20.0*f)*grow
			var angle := heading.angle()+sin(age*12.0-f*5.0)*0.19
			_stamp(RING, p, Vector2(sz*0.78,sz), angle, fade*(0.65+0.35*f))
			_stamp(SHARDS, p, Vector2.ONE*sz, age*5.0+f*TAU, fade*0.28)
		if age < 0.62:
			_stamp(VORTEX, center-heading*length+Vector2.UP*22.0, Vector2(44,65), heading.angle(), fade*(1.0-clampf((age-0.4)/0.22,0.0,1.0)))
		if age >= 1.3:
			var end_f := clampf((age-1.3)/0.25,0.0,1.0)
			_stamp(BURST, center+Vector2.UP*22.0, Vector2.ONE*(45.0+40.0*end_f), 0.0, fade)
			_stamp(CRYSTALS, center+Vector2.UP*12.0, Vector2(65,58), 0.0, fade)
	for i in range(38):
		var f := fposmod(float(i)*0.618+age*1.3,1.0)
		var a := float(i)*2.399+age*8.0
		var p := center-heading*length*f+side*cos(a)*(radius+7.0)+Vector2.UP*(22.0+sin(a)*radius)*grow
		var size := (2.0+float(i%4))*grow
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*size*2,p+Vector2.RIGHT*size,p+Vector2.DOWN*size,p+Vector2.LEFT*size]),Color(0.68,0.92,1.0,fade))
	for i in range(12):
		var f := fposmod(age*0.8+float(i)/12.0,1.0)
		var p := center-heading*(length+35.0)*f+side*sin(float(i)*2.4)*radius*0.8
		draw_circle(p,8.0+f*10.0,Color(0.65,0.86,1.0,0.055*fade*grow))

func _stamp(tex: Texture2D, p: Vector2, dimensions: Vector2, angle: float, opacity: float) -> void:
	if opacity <= 0.0 or dimensions.x <= 0.0 or dimensions.y <= 0.0:
		return
	draw_set_transform(p, angle, Vector2.ONE)
	draw_texture_rect(tex, Rect2(-dimensions*0.5, dimensions), false, Color(1.0,1.0,1.0,clampf(opacity,0.0,1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
