extends Node2D
const VINE_TEXTURE = preload("res://combat/vfx/elements/earth/vine_bark_atlas_v15.png")
const CURL = preload("res://combat/vfx/elements/earth/vine_curl_v6.png")
const COIL = preload("res://combat/vfx/elements/earth/vine_coil_v6.png")
const WRAP_FRONT = preload("res://combat/vfx/elements/earth/vine_wrap_front_v15.png")
const WRAP_REAR = preload("res://combat/vfx/elements/earth/vine_wrap_rear_v15.png")
const NATURE_FX = preload("res://combat/vfx/elements/earth/nature_pixel_fx.gd")
const API = preload("res://combat/vfx/shared/premium_attack_api.gd")
const PARAMS = preload("res://combat/rules/attack_parameters.gd")
const QUALITY = preload("res://combat/vfx/quality.gd")
var heading := Vector2.RIGHT
var reach := 250.0
var caster: Node2D
var victim: Node2D
var age := 0.0
var capture := false
var hold_time := 0.95
var rear := false
var hand := Vector2.ZERO
var lamp: PointLight2D
var wrap_scale := Vector2.ONE
var launch_target := Vector2.ZERO

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if is_instance_valid(caster):
		hand = to_local(caster.global_position) + heading * 19.0 + Vector2(0,-38)
	if capture and is_instance_valid(victim):
		z_as_relative = false
		z_index = victim.z_index + (-1 if rear else 1)
		global_position = victim.global_position
		for child in victim.get_children():
			if child is Sprite2D and child.texture != null and child.is_visible_in_tree():
				var size: Vector2 = child.get_rect().size * child.scale.abs()
				wrap_scale = Vector2(clampf(size.x / 100.0, 0.50, 1.60), clampf(size.y / 85.0, 0.45, 1.60))
				break
		if not rear:
			lamp = API.light(self, Color(0.62, 0.83, 0.26), 95.0, 0.38, 0.45)
	else:
		z_index = 50
		lamp = API.light(self, Color(0.55, 0.88, 0.22), 72.0, 0.32, 0.30)
		if is_instance_valid(lamp): lamp.position = hand

func _process(delta: float) -> void:
	age += delta
	if capture and is_instance_valid(victim):
		global_position = victim.global_position
		visible = victim.is_visible_in_tree()
		z_index = victim.z_index + (-1 if rear else 1)
	elif capture:
		queue_free()
		return
	if is_instance_valid(lamp):
		if capture:
			lamp.energy = (0.35 + 0.35 * exp(-age * 9.0) + 0.08 * sin(age * 22.0)) * (1.0-smoothstep(hold_time-0.23,hold_time,age))
		else:
			lamp.energy = 0.65 * (1.0-smoothstep(0.08,0.34,age))
	queue_redraw()
	if age >= (hold_time if capture else PARAMS.VINE_END): queue_free()

func pixel(p: Vector2) -> Vector2:
	return p.snapped(Vector2(2,2))

func strand(points: PackedVector2Array, fade: float, width: float = 16.0) -> void:
	if points.size() < 2 or fade <= 0.01: return
	var distance := 0.0
	for j in range(points.size()-1):
		var p := pixel(points[j])
		var q := pixel(points[j+1])
		if p.distance_to(q) < 0.1: continue
		var n1 := (q-points[maxi(0,j-1)]).normalized().orthogonal()
		var n2 := (points[mini(points.size()-1,j+2)]-p).normalized().orthogonal()
		var t := float(j)/float(points.size()-1)
		var t2 := float(j+1)/float(points.size()-1)
		var w := width*(0.88+0.20*sin(t*TAU*1.7+age*2.0)+0.09*cos(t*TAU*4.0))
		var w2 := width*(0.88+0.20*sin(t2*TAU*1.7+age*2.0)+0.09*cos(t2*TAU*4.0))
		if not capture:
			w *= 1.08-0.72*t
			w2 *= 1.08-0.72*t2
		var u := distance/96.0
		distance += p.distance_to(q)
		var v := distance/96.0
		var poly := PackedVector2Array([p-n1*w,q-n2*w2,q+n2*w2,p+n1*w])
		var uv := PackedVector2Array([Vector2(u,0),Vector2(v,0),Vector2(v,1),Vector2(u,1)])
		draw_polygon(poly,PackedColorArray([Color(1,1,1,fade)]),uv,VINE_TEXTURE)

func _draw() -> void:
	if capture:
		var fade := 1.0-smoothstep(hold_time-0.13,hold_time,age)
		var lift := 0.0
		if is_instance_valid(victim) and victim.get("height") != null: lift = float(victim.get("height"))
		if rear: API.shadow(self,Vector2.ZERO,0.0,36.0,0.34*fade)
		var anim_age := age if hold_time <= 0.95 else (minf(age,0.45) if age < hold_time-0.50 else 0.45+age-(hold_time-0.50))
		var frame := clampi(int(anim_age / 0.95 * 32.0),0,31)
		var source := Rect2(float(frame % 8)*124.0,float(floori(float(frame) / 8.0))*124.0,124.0,124.0)
		var atlas: Texture2D = WRAP_REAR if rear else WRAP_FRONT
		draw_texture_rect_region(atlas,Rect2(Vector2(-62.0 * wrap_scale.x,-106.0 * wrap_scale.y-lift),Vector2(124,124)*wrap_scale),source,Color(1,1,1,fade))
		if not rear:
			capture_fx(lift, fade)
			final_impact_fx(lift, fade)
			var impact := smoothstep(0.04,0.13,age)*(1.0-smoothstep(0.16,0.48,age))
			if impact > 0.0:
				draw_set_transform(Vector2.ZERO,0.0,Vector2(1.0,0.65))
				draw_arc(Vector2.ZERO,12.0+maxf(0.0,age-0.12)*95.0,0.0,TAU,32,Color(0.68,0.91,0.31,impact*0.8),3.0)
				draw_set_transform(Vector2.ZERO)
			for j in range(QUALITY.budget(12, 20, 32)):
				var a := float(j)*2.399
				var burst_age := maxf(0.0,age-0.08)
				var p := pixel(Vector2(cos(a)*burst_age*150,sin(a)*burst_age*65-30-burst_age*65-lift+burst_age*burst_age*90.0))
				draw_colored_polygon(PackedVector2Array([p+Vector2(-5,0),p+Vector2(0,-6),p+Vector2(6,-2),p+Vector2(1,5)]),Color(0.15,0.23,0.07,fade*impact))
				draw_colored_polygon(PackedVector2Array([p+Vector2(-3,0),p+Vector2(0,-4),p+Vector2(4,-2),p+Vector2(1,3)]),Color(0.64,0.77,0.24,fade*impact))
		return
	var center := heading*reach
	var side := heading.orthogonal()
	var growth := smoothstep(0.0,PARAMS.VINE_START,age) * (1.0-smoothstep(0.85,1.15,age))
	var fade := 1.0-smoothstep(1.85,PARAMS.VINE_END,age)
	var launch_fade := 1.0-smoothstep(0.78,1.15,age)
	cast_fx()
	if launch_fade > 0.01 and growth > 0.001:
		var shadow_path := PackedVector2Array()
		for j in range(33):
			var t := float(j)/32.0*growth
			shadow_path.append(pixel(center*t+side*sin(t*TAU-age*3.0)*14.0*sin(t*PI)))
		if shadow_path.size() > 1:
			draw_polyline(shadow_path,Color(0.08,0.12,0.04,0.18*launch_fade),12.0,false)
			draw_polyline(shadow_path,Color(0.08,0.12,0.04,0.16*launch_fade),6.0,false)
		for k in range(2):
			var pts := PackedVector2Array()
			for j in range(49):
				var t := float(j)/48.0*growth
				var phase := t*TAU*(0.65+float(k)*0.23)-age*(5.0+float(k)*1.2)+float(k)*2.8
				var envelope := sin(t*PI)*smoothstep(0.0,0.15,t)
				var ground := hand.lerp(center-Vector2(0,12),t)
				var h := (26.0+float(k)*5.0+sin(phase+0.8)*8.0)*envelope
				pts.append(ground+side*(sin(phase)*8.0+sin(t*TAU*1.3+float(k))*3.0)*envelope-Vector2(0,h))
			strand(pts,launch_fade,6.5-float(k)*1.6)
			if k == 0: trail_fx(pts, launch_fade)
			for idx in range(7, pts.size()-2, 8):
				var root := pixel(pts[idx])
				var tangent := (pts[idx+1]-pts[idx-1]).normalized()
				var normal := tangent.orthogonal() * (1.0 if (idx+k)%2 == 0 else -1.0)
				var tip_leaf := pixel(root+normal*(10.0+sin(age*12.0+idx)*3.0)+tangent*6.0)
				draw_colored_polygon(PackedVector2Array([root,root+normal*8.0-tangent*3.0,tip_leaf,root+tangent*7.0]),Color(0.18,0.30,0.07,launch_fade))
				draw_line(root,tip_leaf,Color(0.68,0.82,0.30,launch_fade),2.0,false)
			if growth > 0.12:
				var tip := pts[pts.size()-1]
				var tangent := (tip-pts[pts.size()-2]).angle()
				draw_set_transform(tip,tangent,Vector2.ONE)
				draw_texture_rect(CURL,Rect2(-9,-10,18,20),false,Color(1,1,1,launch_fade))
				draw_set_transform(Vector2.ZERO)
			if pts.size() > 30 and growth > 0.35:
				for branch in range(2):
					var idx := 15+branch*13
					var root := pts[idx]
					var tangent := (pts[idx+1]-root).normalized()
					var bend := tangent.orthogonal() * (1.0 if (k+branch)%2 == 0 else -1.0)
					var twig := PackedVector2Array()
					for m in range(9):
						var f := float(m)/8.0
						twig.append(root+tangent*f*18.0+bend*sin(f*3.0)*9.0-Vector2(0,f*8.0))
					strand(twig,launch_fade,2.1)
	if age >= PARAMS.VINE_START:
		# Low footprint only: the actual hit feedback owns the body wrap.
		var rise := smoothstep(PARAMS.VINE_START,0.60,age)*(1.0-smoothstep(1.65,PARAMS.VINE_END,age))
		var radius := PARAMS.VINE_RADIUS
		API.shadow(self,center,0.0,radius,0.12*fade)
		for k in range(4):
			var pts := PackedVector2Array()
			for j in range(19):
				var t := float(j)/18.0
				var a := float(k)*TAU/4.0+t*0.95
				var r := radius*(0.20+0.75*t)*rise
				pts.append(center+Vector2(cos(a),sin(a))*r-Vector2(0,sin(t*PI)*5.0))
			strand(pts,fade*rise*0.85,4.5-float(k%2))

# V16: purely visual overlays. No gameplay state or hit detection.
func mote(p: Vector2, alpha: float, size: float = 2.0) -> void:
	NATURE_FX.mote(self, p, alpha, size)

func leaf_fx(p: Vector2, angle: float, alpha: float, size: float) -> void:
	NATURE_FX.leaf_fx(self, p, angle, alpha, size)

func cast_fx() -> void:
	var a := 1.0-smoothstep(0.12,0.34,age)
	if a <= 0.01: return
	for j in range(QUALITY.budget(7,11,16)):
		var angle := float(j)*2.399+age*12.0
		var r := lerpf(22.0,3.0,smoothstep(0.0,0.13,age))
		mote(hand+Vector2(cos(angle),sin(angle)*0.72)*r,a,2.0)
	var flash := (1.0-smoothstep(0.04,0.14,age))*0.85
	mote(hand,flash,7.0)
	for j in range(4):
		var ray := Vector2.from_angle(float(j)*PI/2.0+PI/4.0)
		draw_line(pixel(hand+ray*5.0),pixel(hand+ray*(9.0+flash*10.0)),Color(0.78,0.98,0.36,flash),2.0,false)

func trail_fx(points: PackedVector2Array, opacity: float) -> void:
	if points.size() < 3: return
	var count := QUALITY.budget(7,12,18)
	for j in range(count):
		var t := fposmod(float(j)/float(count)+age*1.7,1.0)
		var idx := clampi(int(t*float(points.size()-1)),1,points.size()-2)
		var tangent := (points[idx+1]-points[idx-1]).normalized()
		var drift := tangent.orthogonal()*sin(float(j)*2.4+age*8.0)*(4.0+7.0*t)
		var a := opacity*sin(t*PI)*0.8
		if j%2 == 0:
			leaf_fx(points[idx]+drift,age*7.0+float(j),a,6.0)
		else:
			mote(points[idx]+drift,a,2.0)

func capture_fx(lift: float, opacity: float) -> void:
	var burst := smoothstep(0.0,0.045,age)*(1.0-smoothstep(0.12,0.48,age))
	var t := maxf(0.0,age-0.035)
	var center := Vector2(0,-35.0*wrap_scale.y-lift)
	# Ground dust remains on the ground, independent of victim height.
	for j in range(QUALITY.budget(6,10,16)):
		var angle := float(j)*2.399
		var ground := Vector2(cos(angle)*t*100.0,sin(angle)*t*65.0)
		var dust := pixel(ground-Vector2(0,sin(clampf(t/0.45,0.0,1.0)*PI)*12.0))
		draw_rect(Rect2(dust,Vector2(4,3)),Color(0.58,0.48,0.29,burst*0.55))
		var p := center+Vector2(cos(angle)*t*120.0,sin(angle)*t*70.0-55.0*t+90.0*t*t)
		leaf_fx(p,angle+age*8.0,burst,4.0+float(j%3))
		if j%3 == 0: mote(p+Vector2(4,-4),burst,2.0)
	# Short contact flash and traveling glints on the front of the wrap.
	mote(center,burst*(1.0-smoothstep(0.05,0.15,age)),5.0)
	var pulse := smoothstep(0.12,0.25,age)*(1.0-smoothstep(0.70,0.91,age))*opacity
	for j in range(QUALITY.budget(5,8,12)):
		var f := fposmod(age*1.8+float(j)*0.17,1.0)
		var angle := f*TAU*2.0
		if sin(angle) > 0.0:
			mote(Vector2(cos(angle)*30.0*wrap_scale.x,(-12.0-f*65.0+sin(angle)*9.0)*wrap_scale.y-lift),pulse*0.9,3.0)
	var release := smoothstep(0.65,0.78,age)*(1.0-smoothstep(0.83,0.95,age))
	for j in range(QUALITY.budget(5,8,12)):
		var a := float(j)*2.399
		var dt := maxf(0.0,age-0.65)
		leaf_fx(center+Vector2(cos(a)*(20.0+dt*95.0),sin(a)*20.0+dt*70.0),a+dt*8.0,release,4.0)

# V17: contact-only visual burst; independent of damage and collision.
func final_impact_fx(lift: float, opacity: float) -> void:
	var t := age
	var burst := smoothstep(0.0,0.035,t)*(1.0-smoothstep(0.09,0.38,t))*opacity
	var center := Vector2(0,-35.0*wrap_scale.y-lift)
	if burst > 0.01:
		for j in range(QUALITY.budget(6,10,14)):
			var a := float(j)*2.399
			var ray := Vector2(cos(a),sin(a)*0.68)
			var p := pixel(center+ray*(8.0+t*115.0))
			var q := pixel(p+ray*(5.0+burst*9.0))
			draw_line(p,q,Color(0.42,0.68,0.12,burst),4.0,false)
			draw_line(p,q,Color(0.85,0.98,0.46,burst),2.0,false)
			var ground := pixel(ray*t*125.0)
			var chip := ground-Vector2(0,maxf(0.0,70.0*t-140.0*t*t))
			draw_rect(Rect2(chip,Vector2(4,3)),Color(0.32,0.22,0.09,burst))
			draw_rect(Rect2(chip,Vector2(3,1)),Color(0.68,0.52,0.25,burst))
	var ring := smoothstep(0.02,0.07,t)*(1.0-smoothstep(0.14,0.38,t))*opacity
	if ring > 0.01:
		var r := 9.0+t*105.0
		for j in range(16):
			var a := float(j)*TAU/16.0
			var b := a+0.24
			var p := pixel(Vector2(cos(a),sin(a)*0.65)*r)
			var q := pixel(Vector2(cos(b),sin(b)*0.65)*r)
			draw_line(p,q,Color(0.79,0.92,0.38,ring),2.0,false)
