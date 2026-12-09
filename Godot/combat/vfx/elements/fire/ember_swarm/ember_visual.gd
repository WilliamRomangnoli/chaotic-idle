extends Node2D
const EMBER = preload("res://combat/vfx/elements/fire/ember_swarm/ember.png")
const BURST = preload("res://combat/vfx/elements/fire/ember_swarm/burst.png")
const FLAME = preload("res://combat/vfx/elements/fire/ember_swarm/flame.png")
const TRAVEL = [preload("res://combat/vfx/elements/fire/lavalanche/travel0.png"), preload("res://combat/vfx/elements/fire/lavalanche/travel1.png"), preload("res://combat/vfx/elements/fire/lavalanche/travel2.png")]
const IMPACTS = [preload("res://combat/vfx/elements/fire/lavalanche/impact0.png"), preload("res://combat/vfx/elements/fire/lavalanche/impact1.png"), preload("res://combat/vfx/elements/fire/lavalanche/impact2.png"), preload("res://combat/vfx/elements/fire/lavalanche/impact3.png"), preload("res://combat/vfx/elements/fire/lavalanche/impact4.png")]
const CAST = [preload("res://combat/vfx/elements/fire/lavalanche/cast0.png"), preload("res://combat/vfx/elements/fire/lavalanche/cast1.png"), preload("res://combat/vfx/elements/fire/lavalanche/cast2.png"), preload("res://combat/vfx/elements/fire/lavalanche/cast3.png"), preload("res://combat/vfx/elements/fire/lavalanche/cast4.png")]
const SMOKE = [preload("res://combat/vfx/elements/fire/lavalanche/smoke_v6_0.png"), preload("res://combat/vfx/elements/fire/lavalanche/smoke_v6_1.png"), preload("res://combat/vfx/elements/fire/lavalanche/smoke_v6_2.png"), preload("res://combat/vfx/elements/fire/lavalanche/smoke_v6_3.png"), preload("res://combat/vfx/elements/fire/lavalanche/smoke_v6_4.png"), preload("res://combat/vfx/elements/fire/lavalanche/smoke_v6_5.png")]
const ORB = [preload("res://combat/vfx/elements/fire/orb.png")]
const GLOW = [preload("res://combat/vfx/elements/fire/lavalanche/glow_v8.png")]
const SCORCH = [preload("res://combat/vfx/elements/fire/scorch.png")]
const FIRE = [preload("res://combat/vfx/elements/fire/library/inferno_gust_premium_v2/v11_flame.png")]
var complete := false
var age := 0.0
var delay := 0.9
var center := Vector2.ZERO
var radius := 100.0
var origin := Vector2.ZERO
var particles: Array[Dictionary] = []
func begin(point: Vector2, r: float, d: float) -> void:
	particles.clear()
	age = 0.0
	complete = false
	center = point
	radius = r
	delay = maxf(d, 0.3)
	origin = point.normalized() * 18.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 54197
	var count := 48 if OS.has_feature("mobile") or OS.has_feature("web") else 80
	for i in range(count):
		var a := rng.randf_range(0.0, TAU)
		var p := center + Vector2.from_angle(a) * sqrt(rng.randf()) * radius * 0.92
		particles.append({"p":p,"start":rng.randf_range(0.04, minf(0.25, delay * 0.35)),"end":delay + rng.randf_range(-0.035,0.065),"h":rng.randf_range(85.0,155.0),"size":rng.randf_range(12.0,23.0)})
func _process(dt: float) -> void:
	age += dt
	complete = age > delay + 2.1
	queue_redraw()
func _point(p: Dictionary, t: float) -> Vector2:
	return origin.lerp(p.p,t) - Vector2(0,18.0*(1.0-t)+4.0*float(p.h)*t*(1.0-t))
func _sprite(tex: Texture2D, pos: Vector2, size: Vector2, tint: Color = Color.WHITE) -> void:
	draw_texture_rect(tex, Rect2(pos-size*0.5,size),false,tint)
func _draw() -> void:
	if age < 0.25:
		var u := age / 0.25
		var hand := origin - Vector2(0,18)
		_sprite(GLOW[0],hand,Vector2.ONE*65,Color(1,0.38,0.06,0.35*sin(PI*u)))
		_sprite(CAST[mini(4,int(u*5))],hand,Vector2.ONE*40)
	for p in particles:
		if age < float(p.start): continue
		var t := clampf((age-float(p.start))/(float(p.end)-float(p.start)),0.0,1.0)
		var sz := float(p.size)
		var landing: Vector2 = p.p
		if t < 1.0:
			var pos := _point(p,t)
			var prev := _point(p,maxf(0.0,t-0.025))
			var launch_fade := smoothstep(0.0,0.08,t)
			var heat := 0.88 + 0.12 * sin(age*24.0+sz)
			var ground := origin.lerp(landing,t)
			draw_set_transform(ground,0.0,Vector2(1,0.48))
			draw_circle(Vector2.ZERO,sz*0.24,Color(0,0,0,0.23 * (1.0 - 0.55 * sin(PI*t)) * launch_fade))
			draw_set_transform(Vector2.ZERO)
			for j in range(1,5):
				var a := _point(p,maxf(0.0,t-float(j)*0.025))
				var b := _point(p,maxf(0.0,t-float(j-1)*0.025))
				draw_line(a,b,Color(1,0.30,0.025,(0.65-float(j)*0.12)*launch_fade),maxf(1.0,sz*0.13-float(j)*0.45))
			var heading := (pos-prev).angle()
			draw_set_transform(pos,heading)
			_sprite(TRAVEL[int(age*20+sz)%3],Vector2(-sz*0.55,0),Vector2(sz*3.1,sz*1.15),Color(1,1,1,launch_fade))
			_sprite(ORB[0],Vector2.ZERO,Vector2.ONE*sz*0.65,Color(1,0.85,0.55,0.8*heat*launch_fade))
			draw_set_transform(Vector2.ZERO)
		else:
			var elapsed := age-float(p.end)
			if elapsed < 0.36:
				var u := elapsed/0.36
				_sprite(GLOW[0],landing,Vector2.ONE*sz*3.0,Color(1,0.35,0.04,0.38*pow(1.0-u,2.0)))
				_sprite(IMPACTS[mini(4,int(u*5))],landing-Vector2(0,sz*0.2),Vector2.ONE*sz*2.5,Color(1,1,1,1.0-smoothstep(0.55,1.0,u)))
			if elapsed < 1.85 and int(sz)%3 == 0:
				var fade := 1.0-smoothstep(0.35,1.85,elapsed)
				_sprite(SCORCH[0],landing,Vector2(sz*1.4,sz*0.8),Color(1,1,1,fade*0.6))
				var atlas: Texture2D = FIRE[0]
				var cell := atlas.get_size()/4.0
				var frame := int(elapsed*18+sz)%16
				draw_texture_rect_region(atlas,Rect2(landing-Vector2(sz*0.5,sz),Vector2.ONE*sz),Rect2(Vector2(frame%4,floori(float(frame)/4.0))*cell,cell),Color(1,1,1,fade))
				if elapsed > 0.25:
					_sprite(SMOKE[mini(5,int(elapsed*3))],landing-Vector2(0,elapsed*19),Vector2.ONE*sz*1.5,Color(1,1,1,fade*0.65*smoothstep(0.25,0.55,elapsed)))
