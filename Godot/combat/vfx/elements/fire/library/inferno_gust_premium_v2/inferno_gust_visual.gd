extends Node2D
const PREMIUM = preload("res://combat/vfx/shared/premium_vfx.gd")
const DEPTH = preload("res://combat/vfx/shared/premium_depth.gd")
const BASE = "res://combat/vfx/elements/fire/library/inferno_gust_premium_v2/"
const FIRE = preload(BASE + "v11_flame.png")
const SMOKE = preload(BASE + "v6_smoke.png")
const VFX = preload("res://combat/vfx/vfx_manager.gd")
@export var low_cost := false
var lamp: PointLight2D
var heat: Polygon2D
const HEAT = preload(BASE + "heat_v15.gdshader")
var heading := Vector2.RIGHT
var reach := 220.0
var age := 0.0
var duration := 0.95
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lamp = VFX.light(self, Color(1.0,0.40,0.10), 2.0)
	heat = Polygon2D.new()
	var mat := ShaderMaterial.new()
	mat.shader = HEAT
	heat.material = mat
	heat.show_behind_parent = true
	add_child(heat)
	heat.hide()
func update_effect(time: float) -> void:
	age = time
	if is_instance_valid(lamp):
		lamp.position = heading.normalized()*reach*0.55
		lamp.energy = smoothstep(0.0,0.12,age)*(1.0-smoothstep(0.48,0.9,age))*(0.82+0.12*sin(age*31.0))
	if is_instance_valid(heat):
		var d := heading.normalized()
		var g := smoothstep(0.0,0.28,age)
		var strength := smoothstep(0.04,0.18,age)*(1.0-smoothstep(0.55,0.92,age))
		var lateral := Vector2(-d.y,d.x)
		var end := d*reach*g
		var center := Vector2.UP*25.0
		heat.polygon = PackedVector2Array([center-lateral*65.0,center+end-lateral*65.0,center+end+lateral*65.0,center+lateral*65.0])
		heat.uv = PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
		heat.visible = strength > 0.01 and not d.is_zero_approx()
		heat.material.set_shader_parameter("strength",strength)
	queue_redraw()
func sprite(tex: Texture2D, at: Vector2, size_px: Vector2, frame: int, opacity: float, cell: Vector2) -> void:
	PREMIUM.sprite(self, tex, at, size_px, frame, opacity, cell)
func flow_sprite(at: Vector2, size_px: Vector2, frame: int, opacity: float, dir: Vector2, lean: float, blend: float = 0.0) -> void:
	# Shear along the ground heading while keeping the vertical axis upright.
	var idx := posmod(frame,16)
	var cell := Vector2(96,112)
	var basis_y := Vector2.DOWN-dir*lean
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT,basis_y,at))
	var mix_frame := smoothstep(0.35,0.98,blend)*0.28 if not low_cost else 0.0
	draw_texture_rect_region(FIRE,Rect2(-size_px*0.5,size_px),Rect2(Vector2(idx%4,floori(float(idx)/4.0))*cell,cell),Color(1,1,1,clampf(opacity,0.0,1.0)))
	if mix_frame > 0.01:
		var next_idx := posmod(idx+1,16)
		draw_texture_rect_region(FIRE,Rect2(-size_px*0.5,size_px),Rect2(Vector2(next_idx%4,floori(float(next_idx)/4.0))*cell,cell),Color(1,1,1,clampf(opacity*mix_frame,0.0,1.0)))
	draw_set_transform(Vector2.ZERO)
# Tapered translucent ribbons, with a broad body and a narrow highlight.
func wind_segment(points: PackedVector2Array, power: float, front: bool) -> void:
	PREMIUM.wind_segment(self, age, low_cost, points, power, front)
func helix_phase(f: float, strand: float) -> float:
	return f*TAU*(1.25+0.28*strand)-age*(13.0+3.0*strand)+strand*PI+0.35*sin(f*11.0-age*8.0)
func wind(dir: Vector2, side: Vector2, span: float, growth: float, power: float, front: bool) -> void:
	for strand in range(2):
		var points := PackedVector2Array()
		var samples := 40 if low_cost else 64
		for j in range(samples+1):
			var f := float(j)/float(samples)
			var phase := helix_phase(f, float(strand))
			var r := (5.0+57.0*pow(f,1.35))*growth*(0.85+0.15*sin(f*13.0-age*9.0+float(strand)))
			var lateral := cos(phase)*r
			var depth := lateral*side.y - sin(phase)*r*0.35*(1.0-absf(side.y))
			var visible := (depth>=0.0)==front
			if not visible or f<0.03 or f>0.98:
				wind_segment(points,power,front)
				points.clear()
				continue
			points.append(DEPTH.project(dir*span*f+side*lateral,r*1.12+sin(phase)*r*0.92))
		wind_segment(points,power,front)
# Continuous tapered ribbons in projected ground/height space.
func core(dir: Vector2, side: Vector2, span: float, growth: float, power: float) -> void:
	for layer in range(3):
		var upper := PackedVector2Array()
		var lower := PackedVector2Array()
		var factor := 1.0-float(layer)*0.28
		for j in range(33):
			var f := float(j)/32.0
			var envelope := pow(maxf(0.0,sin(PI*f)),0.55)*lerpf(0.55,1.25,f)
			var wave := (sin(f*19.0-age*22.0)*7.0+sin(f*9.0-age*13.0)*5.0)*growth*envelope
			var ground := dir*span*f+side*wave
			var radius := (8.0+36.0*f)*growth*envelope*factor
			var height := (8.0+42.0*f)*growth
			upper.append(DEPTH.project(ground+side*radius*0.40,height+radius))
			lower.append(DEPTH.project(ground-side*radius*0.40,height-radius*0.65))
		lower.reverse()
		upper.append_array(lower)
		var colors := [Color(0.73,0.13,0.025,0.72),Color(1.0,0.37,0.035,0.82),Color(1.0,0.78,0.23,0.85)]
		var tint: Color = colors[layer]
		tint.a *= power*0.72
		if span > 2.0:
			for j in range(32):
				var quad := PackedVector2Array([upper[j],upper[j+1],upper[64-j],upper[65-j]])
				if j == 0 or j == 31:
					continue
				draw_colored_polygon(quad,tint)
func _draw() -> void:
	var dir := heading.normalized()
	if dir.is_zero_approx(): dir = Vector2.RIGHT
	var side := DEPTH.lateral(dir)
	var growth := smoothstep(0.0,0.28,age)
	var power := smoothstep(0.0,0.08,age)*(1.0-smoothstep(0.53,0.91,age))
	var span := reach*growth
	var release := smoothstep(0.53,0.91,age)
	var tick := floori(age*24.0)
	var frame_blend := fposmod(age*24.0,1.0)
	if power > 0.001:
		for i in range(8):
			var f := (float(i)+0.5)/8.0
			draw_set_transform(dir*span*f,0.0,Vector2(1.0,0.42))
			draw_circle(Vector2.ZERO,(10.0+30.0*f)*growth,Color(0.12,0.06,0.03,0.17*power))
			for ring in range(3):
				var radius := (15.0+34.0*f)*growth*(1.0-float(ring)*0.22)
				draw_circle(Vector2.ZERO,radius,Color(1.0,0.32+0.10*float(ring),0.06,0.045*power))
			draw_set_transform(Vector2.ZERO)
		wind(dir,side,span,growth,power,false)
		core(dir,side,span,growth,power)
		# Three staggered lanes, sorted by ground contact, not sprite center.
		var flames: Array[Dictionary] = []
		for lane in range(-1, 2):
			for i in range(9 if lane == 0 else 3):
				var count := 9.0 if lane == 0 else 3.0
				var f := clampf((float(i)+0.45+0.18*absf(float(lane))+0.22*sin(age*12.0-float(i)*0.8))/count,0.02,0.98)
				var local_fade := 1.0-smoothstep(0.0,0.52,release-f*0.48)
				var spread := (3.0+36.0*pow(f,1.3))*growth
				var phase := helix_phase(f, float(lane+1)*0.5)
				var sway := (sin(float(i)*2.1+age*9.0+float(lane))*7.0+cos(phase)*8.0)*f*growth
				var ground := dir*span*f+side*(float(lane)*spread+sway)
				var variation := 0.88+0.16*sin(float(i)*2.4+float(lane)*1.7+age*7.0)
				var scale_factor := 1.0 if lane == 0 else 0.66
				var size_px := Vector2(51.0+99.0*f,38.0+108.0*f)*growth*variation*scale_factor
				var center := DEPTH.project(ground,size_px.y*0.40+sin(phase)*7.0*f*growth)
				center += dir*size_px.y*0.22
				flames.append({"ground_y":ground.y,"center":center,"size":size_px,"frame":tick+i*3+lane*5,"alpha":power*local_fade*(1.0 if lane == 0 else 0.48)})
		flames.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["ground_y"]) < float(b["ground_y"]))
		for flame in flames:
			flow_sprite(flame["center"],flame["size"],flame["frame"],flame["alpha"],dir,(0.60+0.18*sin(age*11.0+float(flame["frame"])*0.7))*growth,frame_blend)
		var flare := smoothstep(0.23,0.38,age)*(1.0-smoothstep(0.48,0.69,age))
		if flare > 0.01:
			flow_sprite(DEPTH.project(dir*span*0.92,46.0),Vector2(132,142)*growth,tick+5,flare*0.85,dir,0.65)
		wind(dir,side,span,growth,power,true)
		for i in range(12 if low_cost else 24):
			var f := fposmod(age*2.4+float(i)/18.0,1.0)
			var phase := helix_phase(f,0.0)
			var at := DEPTH.project(dir*span*f+side*cos(phase)*32.0*f*growth,(12.0+65.0*f+sin(phase)*18.0*f)*growth)
			draw_rect(Rect2(at.round(),Vector2(2,2)),Color(1.0,0.62,0.19,power*sin(PI*f)))
	if age >= 0.43:
		var t := clampf((age-0.43)/0.52,0.0,1.0)
		for i in range(4):
			sprite(SMOKE,DEPTH.project(dir*reach*(0.42+0.15*float(i))+dir*18.0*t+side*sin(float(i)*2.4)*12.0*t,30.0+45.0*t),Vector2(90,65)*(0.7+t*0.6),mini(15,floori(t*16.0)),smoothstep(0.0,0.22,t)*(1.0-smoothstep(0.65,1.0,t))*0.39,Vector2(256,128))

	if age > 0.52 and age < duration:
		var fade := smoothstep(0.52,0.59,age)*(1.0-smoothstep(0.65,duration,age))
		for i in range(7 if low_cost else 14):
			var f := float(i)/13.0
			var drift := (age-0.52)*70.0
			var at := DEPTH.project(dir*(reach*(0.35+0.6*f)+drift*0.25)+side*sin(float(i)*2.39)*35.0*f,15.0+drift+f*35.0)
			draw_rect(Rect2(at.round(),Vector2(2,2)),Color(1.0,0.38+0.3*f,0.09,fade*0.7*(0.65+0.35*sin(float(i)*2.1+age*28.0))))
