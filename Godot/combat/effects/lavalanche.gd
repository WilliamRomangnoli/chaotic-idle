class_name Lavalanche
extends Node2D
signal hit(target: Node)
const API = preload("res://combat/vfx/shared/premium_attack_api.gd")
const DEPTH = preload("res://combat/vfx/shared/premium_depth.gd")
const QUALITY = preload("res://combat/vfx/quality.gd")
const PATH = "res://combat/vfx/elements/fire/lavalanche/"
const RADIUS := 24.0
const FALL_TIME := 1.75
const HAND_EXTRA_HEIGHT := 18.0

# Visual-only height gradient; contact and gameplay coordinates remain unchanged.
func _beam_height(u: float) -> float:
	return 18.0 + HAND_EXTRA_HEIGHT * (1.0 - clampf(u, 0.0, 1.0))
var caster: Node2D
var target: Node2D
var local_damage := false
var impact_at := Vector2.ZERO
var impact_age := 0.0
var contact_distance := 0.0
var impact_release_age := 0.0
var previous := Vector2.ZERO
var damage: float = 0.0
var cast_origin := Vector2.INF
var age := 0.0
var landed := false
var start := Vector2.ZERO
var heading := Vector2.RIGHT
var cast_frames: Array[Texture2D] = []
var travel_frames: Array[Texture2D] = []
var flow_frames: Array[Texture2D] = []
var head_frames: Array[Texture2D] = []
var beam_frames: Array[Texture2D] = []
var magma_frames: Array[Texture2D] = []
var crust_frames: Array[Texture2D] = []
var smoke_frames: Array[Texture2D] = []
var impact_frames: Array[Texture2D] = []
var glow_texture: Texture2D = preload("res://combat/vfx/elements/fire/lavalanche/glow_v8.png")
var glow_nodes: Array[PointLight2D] = []
var heat: Polygon2D
var heat_material: ShaderMaterial

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	start = Vector2.ZERO
	heading = heading.normalized()
	previous = heading * 30.0
	for i in range(5): cast_frames.append(load(PATH + "cast%d.png" % i) as Texture2D)
	for i in range(3): travel_frames.append(load(PATH + "travel%d.png" % i) as Texture2D)
	for i in range(3):
		flow_frames.append(load(PATH + "flow%d.png" % i) as Texture2D)
		head_frames.append(load(PATH + "head%d.png" % i) as Texture2D)
	for i in range(3): beam_frames.append(load(PATH + "beam%d.png" % i) as Texture2D)
	for i in range(8): magma_frames.append(load(PATH + "magma%d.png" % i) as Texture2D)
	for i in range(8): impact_frames.append(load(PATH + "impact%d.png" % i) as Texture2D)
	for i in range(12): crust_frames.append(load(PATH + "crust%d.png" % i) as Texture2D)
	for i in range(6): smoke_frames.append(load(PATH + "smoke_v6_%d.png" % i) as Texture2D)
	_setup_polish()
func _setup_polish() -> void:
	for i in range(3):
		var light := PointLight2D.new()
		light.texture = glow_texture
		light.color = Color(1.0,0.43,0.12)
		light.texture_scale = 1.15 if i == 2 else 0.72
		light.energy = 0.0
		light.shadow_enabled = false
		add_child(light)
		glow_nodes.append(light)
	if QUALITY.level() > 0:
		heat = Polygon2D.new()
		heat.z_index = -1
		heat_material = ShaderMaterial.new()
		heat_material.shader = preload("res://combat/vfx/elements/fire/lavalanche/heat_v8.gdshader")
		heat.material = heat_material
		add_child(heat)
func _update_polish() -> void:
	var fade := 1.0-smoothstep(FALL_TIME,FALL_TIME+0.30,age)
	var active := smoothstep(0.25,0.43,age)*fade
	var end := tip()
	var hand := heading*12.0
	for i in range(glow_nodes.size()):
		var light := glow_nodes[i]
		light.position = DEPTH.project(hand.lerp(end,float(i)*0.5), _beam_height(float(i)*0.5))
		light.energy = active*(0.19+0.035*sin(age*19.0+float(i)))
		if i == 2 and landed:
			light.energy = maxf(light.energy,0.32*(1.0-smoothstep(0.0,0.65,impact_release_age)))
		if i == 0 and age < 0.25:
			light.energy = 0.20*smoothstep(0.0,0.25,age)
	if is_instance_valid(heat):
		var side := heading.orthogonal()*26.0
		var a := DEPTH.project(hand,_beam_height(0.0))
		var b := DEPTH.project(end,18.0)
		heat.visible = active > 0.01 and a.distance_to(b)>8.0
		heat.polygon = PackedVector2Array([a-side*0.25,b-side,b+side,a+side*0.25])
		heat.uv = PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
		heat_material.set_shader_parameter("strength",active)
func tip() -> Vector2:
	return heading * (contact_distance if landed else clampf((age-0.25)*420.0,0.0,450.0))
func confirm_hit(at: Vector2) -> void:
	if landed: return
	contact_distance = clampf(to_local(at).dot(heading), 12.0, 450.0)
	landed = true
	impact_at = heading * contact_distance
	impact_age = 0.0
func _process(delta: float) -> void:
	age += delta
	if is_instance_valid(caster) and age < FALL_TIME:
		global_position = caster.global_position
	if landed:
		impact_age += delta
		if age >= FALL_TIME:
			impact_release_age += delta
	if local_damage and not landed and age >= 0.25 and age < FALL_TIME:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Node2D:
				var offset := to_local(e.global_position)
				var forward := offset.dot(heading)
				if forward >= 0.0 and forward <= tip().length() and absf(offset.cross(heading)) <= RADIUS:
					confirm_hit(e.global_position)
					hit.emit(e)
					if damage > 0.0 and e.has_method("take_damage"): e.call("take_damage",damage)
					break
	if age >= FALL_TIME + 0.95: queue_free()
	elif not landed and age >= FALL_TIME + 0.35: queue_free()
	_update_polish()
	queue_redraw()
func _sprite(tex: Texture2D, at: Vector2, size: Vector2, angle: float, opacity: float = 1.0) -> void:
	if tex == null: return
	draw_set_transform(at, angle)
	draw_texture_rect(tex, Rect2(-size * 0.5, size), false, Color(1,1,1,opacity))
	draw_set_transform(Vector2.ZERO)
func _draw() -> void:
	if cast_frames.is_empty(): return
	var hand := heading * 12.0
	var fade := 1.0-smoothstep(FALL_TIME,FALL_TIME+0.30,age)
	if age < 0.25:
		_sprite(cast_frames[API.frame_at(age,0.25,5)], DEPTH.project(hand,_beam_height(0.0)), Vector2(70,40), heading.angle())
	elif fade > 0.0:
		var end := tip()
		var axis := end-hand
		var length := axis.length()
		if axis.dot(heading) > 2.0:
			API.shadow(self,end,16.0,25.0,0.22*fade)
			var visual_axis := DEPTH.project(end,18.0) - DEPTH.project(hand,_beam_height(0.0))
			var angle := visual_axis.angle()
			var unit := axis.normalized()
			var width := 94.0 * (0.96 + 0.04*sin(age*21.0))
			var mid := hand + axis*0.5
			for j in range(8):
				var u := (float(j)+0.5)/8.0
				API.shadow(self,hand+axis*u,12.0,10.0+u*27.0,0.16*fade)
			# Full reference silhouette: no repeating projectile heads or seams.
			_sprite(crust_frames[int(age*18.0)%12],DEPTH.project(mid,_beam_height(0.5)),Vector2(visual_axis.length(),width),angle,fade)
			for j in range(QUALITY.budget(5,9,13)):
				var u := fposmod(age*1.35+float(j)*0.173,1.0)
				var w := 5.0+u*17.0
				var point := hand+axis*u+unit.orthogonal()*sin(float(j)*4.7+age*8.0)*w*0.35
				_sprite(magma_frames[(int(age*20.0)+j)%8],DEPTH.project(point,_beam_height(u)),Vector2(minf(28.0,length*minf(u,1.0-u)*2.0),w),angle,0.22*fade)
			for j in range(QUALITY.budget(8,14,22)):
				var u := fposmod(age*1.8+float(j)*0.137,1.0)
				var point := hand+axis*u+unit.orthogonal()*sin(float(j)*4.7+age*12.0)*(2.0+u*19.0)
				var pixel := DEPTH.project(point,_beam_height(u))
				var r := 1.0+u*float(2+j%4)
				draw_set_transform(pixel,angle+float(j)*0.7)
				draw_colored_polygon(PackedVector2Array([Vector2(-r,0),Vector2(-r*0.4,-r),Vector2(r,-r*0.5),Vector2(r*0.7,r*0.6)]),Color(0.16,0.09,0.06,fade))
				draw_line(Vector2(-r*0.4,-r),Vector2(r,-r*0.5),Color(1.0,0.42,0.07,fade),1.0)
				draw_set_transform(Vector2.ZERO)
			for j in range(QUALITY.budget(5,9,15)):
				var u := fposmod(age*0.9+float(j)*0.217,1.0)
				var side := 1.0 if j%2==0 else -1.0
				var p := hand+axis*u+unit.orthogonal()*side*(8.0+u*30.0)
				draw_circle(DEPTH.project(p,_beam_height(u)+sin(u*PI)*10.0),1.0+float(j%3),Color(1.0,0.45,0.06,fade*(1.0-u)))
			_sprite(cast_frames[2+int(age*20.0)%3], DEPTH.project(hand,_beam_height(0.0)), Vector2(40,30), heading.angle(),fade)
	if landed and impact_release_age < 0.95:
		# Both the beam and impact use the same fixed contact and projection.
		var release := impact_release_age
		var t := minf(impact_age, 0.16) if impact_age < 0.16 else 0.16 + 0.12*(0.5+0.5*sin((impact_age-0.16)*15.0))
		if release > 0.0: t = 0.16 + release*0.79/0.95
		var idx := API.frame_at(t,0.95,8)
		var opacity := 1.0-smoothstep(0.22,0.95,release)
		var center := DEPTH.project(impact_at,18.0)
		var pulse := 1.0 + 0.045*sin(age*24.0)
		_sprite(impact_frames[idx], center, Vector2(180,120)*pulse, heading.angle(),opacity)
		if release < 0.30:
			draw_circle(center, 8.0*pulse, Color(1.0,0.65,0.12,0.55*opacity))
		var count := QUALITY.budget(14,24,36)
		for i in range(count):
			var a := float(i)*2.39996
			var p := Vector2(cos(a),sin(a)*0.7071)*(30.0+float(i%5)*12.0)*t*2.0
			var h := maxf(0.0, sin(minf(t*3.0,PI))*float(12+i%7*6))
			var alpha := (1.0-clampf(t/0.95,0.0,1.0))*opacity
			API.shadow(self,impact_at+p,h,2.0,alpha*0.25)
			draw_circle(DEPTH.project(impact_at+p,h),1.5+float(i%3),Color(1.0,0.35+float(i%3)*0.15,0.04,alpha))

		# Independent ballistic lava jets, cooling debris and rising ash.
		for j in range(QUALITY.budget(8,14,20)):
			var phase := fposmod(impact_age+float(j)*0.071,0.58) if release <= 0.0 else release+float(j%4)*0.045
			if phase < 0.0: continue
			var a := float(j)*2.39996
			var direction := Vector2(cos(a),sin(a)*0.7071)
			var speed := 55.0+float(j%7)*15.0
			var ground := impact_at+direction*speed*phase
			var height := maxf(0.0,phase*(140.0+float(j%5)*18.0)-phase*phase*250.0)
			var jet_alpha := smoothstep(0.0,0.045,phase)*(1.0-smoothstep(0.35,0.58,phase))*opacity
			var hot := 1.0-smoothstep(0.12,0.65,phase)
			var pixel := DEPTH.project(ground,height)
			API.shadow(self,ground,height,3.0,jet_alpha*0.22)
			var tint := Color(0.22,0.12,0.09,jet_alpha).lerp(Color(1.0,0.55,0.06,jet_alpha),hot)
			draw_line(pixel-direction*float(4+j%5),pixel,tint,2.0+float(j%3))
			if hot > 0.5: draw_circle(pixel,1.5,Color(1.0,0.86,0.32,jet_alpha))
		for j in range(QUALITY.budget(3,5,7)):
			var phase := fposmod(impact_age+float(j)*0.137,0.83)-0.06 if release <= 0.0 else release+float(j)*0.045
			if phase <= 0.0: continue
			var a := float(j)*2.39996
			var ground := impact_at+Vector2(cos(a),sin(a)*0.7)*(12.0+phase*40.0)
			var size := 28.0+phase*48.0
			_sprite(smoke_frames[j%6],DEPTH.project(ground,15.0+phase*65.0),Vector2(size,size*0.75),0.0,sin(clampf(phase/0.83,0.0,1.0)*PI)*0.60*opacity)

		# Fine ash and cooling embers, independent from the impact sprite clock.
		for j in range(QUALITY.budget(5,9,14)):
			var p := fposmod(impact_age+float(j)*0.117,0.9) if release <= 0.0 else release+float(j%4)*0.08
			var alpha := smoothstep(0.0,0.08,p)*(1.0-smoothstep(0.48,0.9,p))*opacity
			var a := float(j)*2.39996
			var ground := impact_at+Vector2(cos(a),sin(a)*0.7071)*p*float(30+j%5*9)
			var pixel := DEPTH.project(ground,18.0+p*48.0)
			var tint := Color(0.29,0.22,0.18,alpha).lerp(Color(1.0,0.67,0.19,alpha),1.0-smoothstep(0.12,0.48,p))
			draw_rect(Rect2(pixel,Vector2(2.0,2.0)),tint)
