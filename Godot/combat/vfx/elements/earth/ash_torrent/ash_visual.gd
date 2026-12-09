extends Node2D
var waves: Array[Texture2D] = []
var rocks: Array[Texture2D] = []
var breaks: Array[Texture2D] = []
const DEPTH = preload("res://combat/vfx/shared/premium_depth.gd")
const API = preload("res://combat/vfx/shared/premium_attack_api.gd")
const QUALITY = preload("res://combat/vfx/quality.gd")
var heading := Vector2.RIGHT
var age := 0.0
const REACH := 260.0
const START := 0.15
const TRAVEL := 0.77
const END := START + TRAVEL
const LIFETIME := 1.55
const SPRITE_DIR := "res://combat/vfx/elements/earth/ash_torrent/"

func _load_frames(prefix: String) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for i in range(6):
		var path: String = SPRITE_DIR + prefix + str(i) + ".png"
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = ResourceLoader.load(path) as Texture2D
		if tex == null:
			push_warning("Ash Torrent: missing texture " + path)
		frames.append(tex)
	return frames

func _ready() -> void:
	waves = _load_frames("wave")
	rocks = _load_frames("rock")
	breaks = _load_frames("break")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func update_effect(delta: float) -> void:
	age += delta
	queue_redraw()
# Continuous curling cross section: foot, rising back, overhanging lip.
# Open crescent in ground space, with a leaning crest rather than a barrel.
func profile(t: float) -> Vector2:
	return Vector2(-27.0 + 42.0*pow(t,1.55), 66.0*sin(t*PI*0.5))
func point_at(front: Vector2, h: Vector2, side: Vector2, x: float, t: float, strength: float, fold: float) -> Vector2:
	var v := profile(t)
	var edge := 0.55 + 0.45*sqrt(maxf(0.0,1.0-x*x))
	var ground := front + side*x*66.0*strength + h*(v.x + 42.0*x*x + fold*24.0*t)*strength
	return DEPTH.project(ground,v.y*edge*strength*(1.0-fold*0.88))
func _draw() -> void:
	if waves.size() != 6 or rocks.size() != 6 or breaks.size() != 6:
		return
	var h := heading.normalized()
	if h.length_squared() < 0.01: h = Vector2.RIGHT
	var side := DEPTH.lateral(h)
	var u := clampf((age-START)/TRAVEL,0.0,1.0)
	var front := h*REACH*u
	var strength := lerpf(0.35,1.0,smoothstep(0.0,0.40,u))
	var fold := smoothstep(END,1.30,age)
	var fade := 1.0-smoothstep(1.04,LIFETIME,age)
	API.shadow(self,front,24.0,60.0*strength,0.36*fade)
	if age < START:
		return
	_draw_trail(h,side,u)
	_draw_ash(front,h,side,strength,fold,fade,false)
	_draw_heat(front,h,side,strength,fold,fade,false)
	_draw_lava_base(front,h,side,strength,fold,fade)
	var frame := mini(5, int(smoothstep(0.0, 0.95, u)*6.0))
	var tex: Texture2D = waves[frame]
	var size := Vector2(176.0, 176.0)*strength
	var center := front + Vector2(0,-size.y*0.37)
	var flip := h.x < 0.0
	size.x *= lerpf(1.0,0.94,absf(h.y))
	center = front + Vector2(0,-size.y*0.37)
	if age < END:
		_draw_sprite(tex,center,size,fade,flip)
		# Keep the approved silhouette; soften the next frame transition.
		var blend: float = smoothstep(0.72,1.0,fmod(smoothstep(0.0,0.95,u)*6.0,1.0))
		if frame < 5 and blend > 0.0:
			_draw_sprite(waves[frame+1],center,size,fade*blend*0.85,flip)
	else:
		var idx := mini(5,int(clampf((age-END)/(LIFETIME-END),0.0,0.999)*6.0))
		_draw_sprite(breaks[idx],center,size,fade,flip)
	for i in range(QUALITY.budget(24,40,64)):
		var q := float(i)
		var t := fmod(age*2.1+q*0.137,1.0)
		var ground := front-h*t*65.0+side*sin(q*7.1)*(25.0+t*55.0)*strength+h*fold*t*35.0
		var p := DEPTH.project(ground,sin(t*PI)*(8.0+fmod(q*9.0,40.0)))
		var c := Color(1,0.48,0.12,fade*(1.0-t)) if i%5 == 0 else Color(0.38,0.33,0.28,fade*(1.0-t))
		draw_rect(Rect2(p.floor(),Vector2(2+i%3,2+i%2)),c)

	# Detached crest splinters, following the same travel and collapse clock.
	for i in range(QUALITY.budget(12,20,32)):
		var q := float(i)
		var phase := fmod(age*1.7+q*0.173,1.0)
		var x := sin(q*8.71)*0.92
		var origin := point_at(front,h,side,x,0.84,strength,fold)
		var ground_shard := front + side*x*66.0*strength + h*phase*42.0
		var p := (origin+h*phase*28.0+side*sin(q*4.3)*phase*16.0+Vector2(0,phase*phase*25.0-12.0*sin(phase*PI))).floor()
		API.shadow(self,ground_shard,2.0,4.0,fade*(1.0-phase)*0.24)
		var axis := Vector2.from_angle(q*2.39+phase*2.0)
		var normal := axis.orthogonal()
		var shard_size := (3.0+fmod(q*3.7,6.0))*strength
		var opacity := fade*sin(phase*PI)*smoothstep(0.1,0.45,u)
		draw_colored_polygon(PackedVector2Array([p-axis*shard_size,p+normal*2.0,p+axis*shard_size,p-normal]),Color(0.15,0.13,0.12,opacity))
		draw_line(p-axis*shard_size,p+normal*2.0,Color(0.48,0.43,0.38,opacity),1.0)

	_draw_molten_edges(front,h,side,strength,fold,fade)
	_draw_heat(front,h,side,strength,fold,fade,true)
	_draw_ash(front,h,side,strength,fold,fade,true)
	_draw_impact(front,h,side,strength,fade)

# Low volcanic rubble follows the foot of the original wave, not its crest.
func _draw_lava_base(front: Vector2, h: Vector2, side: Vector2, strength: float, fold: float, fade: float) -> void:
	var count := QUALITY.budget(5,9,13)
	for k in range(count):
		var i := k if side.y >= 0.0 else count-1-k
		var x := -1.0+2.0*float(i)/float(count-1)
		var p := front+side*x*66.0*strength+h*(-27.0+42.0*x*x)*strength
		var size := Vector2(55,55)*strength*(1.0-fold*0.4)
		var heat := fade*(1.0-fold)* (0.7+0.3*sin(age*18.0+float(i)))
		var foot := p.floor()
		draw_circle(foot,9.0*strength,Color(1.0,0.22,0.025,heat*0.20))
		_magma_pool(foot, strength, heat, float(i))
		_draw_sprite(rocks[i%rocks.size()],p-Vector2(0,size.y*0.35),size,fade*(1.0-fold*0.7),h.x<0.0)

# Stable, layered ash clusters. No random allocations or particle nodes.
func _draw_ash(front: Vector2, h: Vector2, side: Vector2, strength: float, fold: float, fade: float, foreground: bool) -> void:
	var count := QUALITY.budget(8,14,22)
	for i in range(count):
		var q := float(i) + (37.0 if foreground else 0.0)
		var phase := fmod(age*1.35+q*0.173,1.0)
		var x := sin(q*7.31)
		if foreground:
			x = absf(x) * (1.0 if side.y >= 0.0 else -1.0)
		var ground := front + side*x*(66.0+phase*19.0)*strength + h*(42.0*x*x-20.0-phase*43.0)*strength
		var p := DEPTH.project(ground,phase*7.0+fold*3.0).floor()
		var opacity := fade*sin(phase*PI)*(0.045 if foreground else 0.15)
		var radius := (4.0+phase*10.0)*strength
		for k in range(4):
			var angle := float(k)*2.4+q
			var center := (p+Vector2.from_angle(angle)*radius*0.45).floor()
			var r := radius*(0.55+0.12*float(k))
			draw_circle(center,r,Color(0.24,0.21,0.18,opacity))
			draw_circle(center+Vector2(-2,-2),r*0.65,Color(0.55,0.48,0.39,opacity*0.55))
		if i%3 == 0:
			var ember := DEPTH.project(ground,12.0+phase*36.0).floor()
			draw_rect(Rect2(ember,Vector2(2,2)),Color(1.0,0.35,0.07,fade*(1.0-phase)))
			draw_rect(Rect2(ember,Vector2.ONE),Color(1.0,0.82,0.38,fade*(1.0-phase)))

# Ground bursts follow the existing visual clock; no gameplay hit changes.
func _draw_impact(front: Vector2, h: Vector2, side: Vector2, strength: float, fade: float) -> void:
	var progress := clampf((age-END)/(LIFETIME-END),0.0,1.0)
	if age < END:
		return
	var opacity := fade*(1.0-progress)
	for i in range(QUALITY.budget(14,24,36)):
		var q := float(i)
		var axis := Vector2.from_angle(q*2.399)
		var ground := front+axis*(12.0+progress*(28.0+fmod(q*13.0,48.0)))*strength
		var height := sin(progress*PI)*(12.0+fmod(q*9.0,32.0))
		var p := DEPTH.project(ground,height).floor()
		API.shadow(self,ground,2.0,4.0,opacity*0.28)
		var size := 2.0+fmod(q*3.7,5.0)
		var normal := axis.orthogonal()
		draw_colored_polygon(PackedVector2Array([p-axis*size,p+normal*size*0.5,p+axis*size,p-normal*size*0.3]),Color(0.13,0.12,0.11,opacity))
		draw_line(p-axis*size,p+normal*size*0.5,Color(0.48,0.43,0.37,opacity),1.0)
		if i%3 == 0:
			draw_line(p,p-axis*8.0,Color(1.0,0.48,0.12,opacity),2.0)
	_draw_burst(front,progress,opacity,strength)
	var ring := PackedVector2Array()
	for i in range(33):
		var angle := TAU*float(i)/32.0
		var offset := Vector2(cos(angle),sin(angle)*0.55)*(10.0+progress*65.0)
		ring.append(front+offset)
	draw_polyline(ring,Color(0.92,0.39,0.12,opacity*0.55),2.0)

func _draw_sprite(tex: Texture2D, center: Vector2, size: Vector2, alpha: float, flip: bool) -> void:
	if tex == null:
		return
	draw_set_transform(center.floor(),0.0,Vector2(-1.0 if flip else 1.0,1.0))
	draw_texture_rect(tex,Rect2(-size*0.5,size),false,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

# World-ground residual marks, strictly visual and bounded by the existing lifetime.
func _draw_trail(h: Vector2, side: Vector2, u: float) -> void:
	for i in range(QUALITY.budget(6,10,16)):
		var q: float = float(i)
		var t: float = q/float(maxi(1, QUALITY.budget(6,10,16)-1))
		if t >= u:
			continue
		var elapsed: float = age-START-t*TRAVEL
		var a: float = (1.0-smoothstep(0.05,0.65,elapsed))*0.65
		var p: Vector2 = (h*REACH*t+side*sin(q*7.3)*32.0).floor()
		var branch: Vector2 = side*(8.0+fmod(q*5.0,12.0))
		var points := PackedVector2Array([p-h*10.0,p+branch*0.3,p+h*5.0+branch,p+h*13.0+branch*0.6])
		draw_polyline(points,Color(0.12,0.08,0.06,a),5.0)
		draw_polyline(points,Color(0.85,0.19,0.025,a*(1.0-smoothstep(0.1,0.45,elapsed))),2.0)
		draw_polyline(points,Color(1.0,0.65,0.19,a*0.8*(1.0-smoothstep(0.05,0.35,elapsed))),1.0)

# Layered pixel-scale magma seams and ballistic embers at the foot.
func _draw_heat(front: Vector2, h: Vector2, side: Vector2, strength: float, fold: float, fade: float, foreground: bool) -> void:
	var count: int = QUALITY.budget(6,10,16)
	for i in range(count):
		var q: float = float(i)
		var x: float = -1.0+2.0*q/float(count-1)
		var p: Vector2 = (front+side*x*66.0*strength+h*(-24.0+42.0*x*x)*strength).floor()
		var heat: float = fade*(1.0-fold*0.65)*(0.72+0.28*sin(age*17.0+q*2.1))
		if not foreground:
			for j in range(3):
				var r: float = (18.0-float(j)*5.0)*strength
				draw_set_transform(p,0.0,Vector2(1.0,0.48))
				draw_circle(Vector2.ZERO,r,Color(1.0,0.21+float(j)*0.12,0.025,heat*0.08))
				draw_set_transform(Vector2.ZERO)
			continue
		var phase: float = fmod(age*2.3+q*0.217,1.0)
		var ground: Vector2 = p+h*phase*19.0+side*sin(q*8.1)*phase*12.0
		var height: float = 4.0+sin(phase*PI)*(20.0+fmod(q*9.0,24.0))*strength
		var spark: Vector2 = DEPTH.project(ground,height).floor()
		var alpha: float = heat*(1.0-phase)
		draw_line(spark,spark-h*5.0+Vector2(0,4),Color(0.95,0.24,0.035,alpha*0.65),2.0)
		draw_rect(Rect2(spark,Vector2(2,2)),Color(1.0,0.78,0.32,alpha))
		if i%3 == 0:
			draw_rect(Rect2(spark+Vector2(1,-1),Vector2.ONE),Color(1.0,0.94,0.65,alpha))

# Irregular molten pockets underneath the rubble, not painted over the crest.
func _magma_pool(p: Vector2, strength: float, heat: float, seed: float) -> void:
	for j in range(3):
		var q: float = float(j) + seed*2.7
		var c: Vector2 = p + Vector2(sin(q*4.7)*8.0,cos(q*3.1)*4.0)*strength
		var r: float = (4.0+fmod(q*3.7,4.0))*strength
		var poly := PackedVector2Array()
		for k in range(7):
			var a: float = TAU*float(k)/7.0
			poly.append((c+Vector2(cos(a),sin(a)*0.48)*r*(0.8+0.2*sin(q+float(k)*5.0))).floor())
		draw_colored_polygon(poly,Color(0.67,0.12,0.025,heat))
		draw_rect(Rect2((c-Vector2(2,1)*strength).floor(),Vector2(4,2)*strength),Color(1.0,0.53,0.08,heat))
		draw_rect(Rect2(c.floor(),Vector2(2,1)*strength),Color(1.0,0.83,0.35,heat))

# Exposed molten pockets along the near edge, with short-lived ballistic sparks.
func _draw_molten_edges(front: Vector2, h: Vector2, side: Vector2, strength: float, fold: float, fade: float) -> void:
	var count: int = QUALITY.budget(5,8,12)
	for i in range(count):
		var q: float = float(i)
		var x: float = -1.0 + 2.0*q/float(count-1)
		var p: Vector2 = (front + side*x*66.0*strength + h*(42.0*x*x-14.0)*strength + Vector2(0,9)*strength).floor()
		var heat: float = fade*(1.0-fold*0.8)*(0.78+0.22*sin(age*15.0+q*2.7))
		_magma_pool(p,strength*0.85,heat,q+17.0)
		var phase: float = fmod(age*2.6+q*0.193,1.0)
		var ground: Vector2 = p + side*sin(q*4.7)*phase*15.0 + h*phase*12.0
		var spark: Vector2 = DEPTH.project(ground, sin(phase*PI)*32.0*strength).floor()
		var a: float = heat*sin(phase*PI)
		draw_rect(Rect2(spark,Vector2(2,3)),Color(1.0,0.36,0.05,a))
		draw_rect(Rect2(spark,Vector2.ONE),Color(1.0,0.87,0.45,a))

# Brief terminal burst, visually tied to the existing end of travel.
func _draw_burst(front: Vector2, progress: float, opacity: float, strength: float) -> void:
	var flash: float = (1.0-smoothstep(0.0,0.30,progress))*opacity
	for j in range(3):
		var radius: float = (12.0+float(j)*8.0+progress*28.0)*strength
		draw_set_transform(front.floor(),0.0,Vector2(1.0,0.48))
		draw_circle(Vector2.ZERO,radius,Color(1.0,0.27+float(2-j)*0.19,0.04,flash*0.13))
		draw_set_transform(Vector2.ZERO)
	for i in range(QUALITY.budget(8,14,22)):
		var q: float = float(i)
		var axis: Vector2 = Vector2.from_angle(q*2.399)
		var ground: Vector2 = front+Vector2(axis.x,axis.y*0.65)*(12.0+progress*(38.0+fmod(q*11.0,30.0)))*strength
		var p: Vector2 = DEPTH.project(ground,sin(progress*PI)*(18.0+fmod(q*7.0,34.0))).floor()
		var a: float = opacity*sin(progress*PI)
		draw_line(p,p-axis*6.0,Color(1.0,0.34,0.06,a),2.0)
		draw_rect(Rect2(p,Vector2(2,2)),Color(1.0,0.83,0.38,a))
