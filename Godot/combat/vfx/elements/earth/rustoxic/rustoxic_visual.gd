extends Node2D
## Cosmetic only. The existing sweep executor remains authoritative.
const DEPTH = preload("res://combat/vfx/shared/premium_depth.gd")
const API = preload("res://combat/vfx/shared/premium_attack_api.gd")
const QUALITY = preload("res://combat/vfx/quality.gd")
const CLOUD = preload("res://combat/vfx/elements/earth/rustoxic/rust_cloud.png")
const WISPS = preload("res://combat/vfx/elements/earth/rustoxic/rust_wisps_v3.png")
const HOLD := 10.0
var heading := Vector2.RIGHT
var reach := 200.0
var travel := 0.75
var age := 0.0
var low_cost := false
func wisp(at: Vector2, size_px: float, frame: int, opacity: float) -> void:
	API.draw_atlas(self, WISPS, at, Vector2.ONE * size_px, Vector2i(4, 4), posmod(frame, 16), opacity)
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	low_cost = QUALITY.level() == 0
func update_effect(t: float) -> void:
	age = t
	queue_redraw()
func puff(at: Vector2, size_px: float, frame: int, opacity: float) -> void:
	var idx := posmod(frame, 16)
	var src := Rect2(Vector2(idx % 4, floori(float(idx)/4.0))*124.0, Vector2(124,124))
	draw_texture_rect_region(CLOUD, Rect2(at-Vector2.ONE*size_px*0.5, Vector2.ONE*size_px), src, Color(1,1,1,clampf(opacity,0.0,1.0)))
func shadow(at: Vector2, radius: float, opacity: float) -> void:
	draw_set_transform(at,0.0,Vector2(1.0,0.7071))
	for j in range(3):
		draw_circle(Vector2.ZERO,radius*(1.0-float(j)*0.19),Color(0.16,0.09,0.05,opacity*0.12))
	draw_set_transform(Vector2.ZERO)
func _draw() -> void:
	var d := heading.normalized()
	if d.is_zero_approx(): d = Vector2.RIGHT
	var side := DEPTH.lateral(d)
	var t := age-0.15-travel
	if t >= HOLD: return
	if age < 0.15:
		var charge := smoothstep(0.0,0.15,age)
		puff(DEPTH.project(d*12.0,24.0),34.0+charge*20.0,0,charge)
		for i in range(6):
			var angle := float(i)*TAU/6.0 + age*12.0
			var at := DEPTH.project(d*12.0+Vector2.from_angle(angle)*(24.0-18.0*charge),24.0)
			draw_rect(Rect2(at.snapped(Vector2(2,2)),Vector2(2,2)),Color(0.9,0.57,0.3,charge))
		charge_detail(d, charge)
		return
	var progress := clampf((age-0.15)/travel,0.0,1.0)
	var center := d*reach*progress
	var fade := 1.0-smoothstep(5.0,HOLD,maxf(t,0.0))
	var spread := 1.0+0.22*smoothstep(0.0,2.0,maxf(t,0.0))
	var breakup := smoothstep(5.0,HOLD,maxf(t,0.0))
	var count := QUALITY.budget(12, 18, 24)
	var points: Array[Dictionary] = []
	for i in range(count):
		var f := float(i)/float(count-1)
		var phase := float(i)*2.399+age*(2.2 if t<0.0 else 0.65)
		var ground: Vector2
		var height: float
		var size_px: float
		if t<0.0:
			var along := maxf(0.0,reach*progress-f*105.0*progress)
			ground = d*along+side*sin(phase)*(12.0+along*0.12)
			height = 20.0+sin(phase+1.0)*12.0+along*0.12
			size_px = 35.0+along*0.24
		else:
			var r := sqrt(f)*44.0*spread + breakup*float(i%5)*5.0
			ground = center+Vector2(cos(phase)*r,sin(phase)*r*0.7071)
			height = 18.0+float(i%5)*12.0+sin(age*1.7+float(i))*6.0+maxf(t,0.0)*1.4
			size_px = (56.0+float(i%4)*9.0)*spread*(1.0-0.42*breakup)
		points.append({"ground":ground,"height":height,"size":size_px,"frame":i%16,"opacity":fade*(0.60+0.12*sin(age*2.0+float(i)))})
	ground_detail(center, d, t, fade, progress)
	for p in points:
		API.shadow(self,p.ground,float(p.height),float(p.size)*0.35,fade*0.12)
	points.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.ground.y)-float(a.height)*0.3 < float(b.ground.y)-float(b.height)*0.3)
	for p in points:
		var at := DEPTH.project(p.ground,float(p.height))
		puff(at,float(p.size),int(p.frame),float(p.opacity)*0.82)
		wisp(at+Vector2(sin(age*1.3+float(p.frame))*8.0,-5.0),float(p.size)*1.12,int(p.frame)+floori(age*5.0),float(p.opacity)*0.55)
	# Impact ring is ground-projected, not a damage area.
	if t>=0.0 and t<0.55:
		var u := t/0.55
		draw_set_transform(center,0.0,Vector2(1.0,0.7071))
		draw_arc(Vector2.ZERO,12.0+u*62.0,0.0,TAU,40,Color(0.74,0.38,0.17,(1.0-u)*0.65),2.0,false)
		draw_set_transform(Vector2.ZERO)
	if t>=0.0 and t<0.8:
		var u := t/0.8
		for i in range(QUALITY.budget(5, 8, 12)):
			var angle := float(i)*2.399
			var ground := center+Vector2(cos(angle),sin(angle)*0.7071)*(12.0+u*48.0)
			wisp(DEPTH.project(ground,8.0+sin(u*PI)*22.0),24.0+u*28.0,i,(1.0-u)*0.65)
	var particles := QUALITY.budget(16, 26, 42)
	for i in range(particles):
		var phase := float(i)*2.399+age*1.4
		var r := (18.0+float(i%9)*6.0)*spread
		var ground := center+Vector2(cos(phase)*r,sin(phase)*r*0.7071)
		var h := 10.0+fposmod(float(i)*13.0+age*18.0,65.0)
		var at := DEPTH.project(ground,h).snapped(Vector2(2,2))
		var col := Color(0.82,0.42,0.19,fade*0.85) if i%3==0 else Color(0.38,0.19,0.10,fade*0.8)
		draw_rect(Rect2(at,Vector2.ONE*float(1+i%3)),col)
		if i%4==0 and not low_cost:
			draw_line(at,at-Vector2(cos(phase)*5.0,sin(phase)*3.0+3.0),Color(0.86,0.48,0.23,fade*0.35),1.0,false)

	air_detail(center, d, t, fade, progress)

# All supplementary effects are cosmetic and use the existing lifetime.
func charge_detail(d: Vector2, charge: float) -> void:
	var origin := DEPTH.project(d*12.0,24.0)
	for i in range(QUALITY.budget(5,8,12)):
		var a := float(i)*2.399+age*16.0
		var offset := Vector2(cos(a),sin(a)*0.7)*(30.0-24.0*charge)
		var at := (origin+offset).snapped(Vector2(2,2))
		draw_line(at,at+offset.normalized()*5.0,Color(0.92,0.61,0.32,charge*0.7),2.0,false)
	wisp(origin,28.0+charge*24.0,3,charge*0.65)

func ground_detail(center: Vector2, d: Vector2, t: float, fade: float, progress: float) -> void:
	var side := DEPTH.lateral(d)
	if t<0.0:
		for i in range(QUALITY.budget(4,7,10)):
			var f := float(i+1)/11.0
			var at := center-d*minf(reach*progress,90.0*f)+side*sin(float(i)*2.4+age*9.0)*18.0
			wisp(DEPTH.project(at,5.0),22.0+f*20.0,i,0.30*(1.0-f))
	else:
		var u := clampf(t/0.85,0.0,1.0)
		for i in range(QUALITY.budget(5,8,12)):
			var a := float(i)*2.399
			var radial := Vector2(cos(a),sin(a)*0.7071)
			if t<0.85:
				var at := center+radial*(10.0+u*48.0)
				wisp(DEPTH.project(at,4.0),18.0+u*24.0,i,(1.0-u)*0.55)
				var chip := DEPTH.project(at,sin(u*PI)*25.0).snapped(Vector2(2,2))
				draw_line(chip,chip+radial*4.0,Color(0.48,0.24,0.12,(1.0-u)*0.9),2.0,false)
			else:
				var at := center+radial*(38.0+sin(age*0.8+float(i))*9.0)
				wisp(DEPTH.project(at,5.0),30.0,i+floori(age*2.0),fade*0.20)

func air_detail(center: Vector2, d: Vector2, t: float, fade: float, progress: float) -> void:
	var side := DEPTH.lateral(d)
	var breakup := smoothstep(5.0,HOLD,maxf(t,0.0))
	for i in range(QUALITY.budget(4,7,10)):
		var a := float(i)*2.399+age*0.85
		var radial := Vector2(cos(a),sin(a)*0.7071)
		var ground := center+radial*(32.0+float(i%3)*7.0+breakup*20.0)
		if t<0.0:
			ground = center-d*minf(reach*progress,float(i)*9.0)+side*sin(a)*20.0
		var h := 28.0+float(i%4)*9.0+sin(a)*6.0
		var at := DEPTH.project(ground,h)
		wisp(at,28.0+float(i%3)*8.0,i+floori(age*3.0),fade*(0.22+breakup*0.12))
		if not low_cost and i%2==0:
			var glint := at.snapped(Vector2(2,2))
			var pulse := 0.5+0.5*sin(age*5.0+float(i)*2.1)
			draw_rect(Rect2(glint,Vector2(2,2)),Color(0.94,0.66,0.38,fade*pulse*0.55))
	if t>=0.0 and t<0.35:
		var u := t/0.35
		wisp(DEPTH.project(center,26.0),42.0+u*45.0,2,(1.0-u)*0.75)
