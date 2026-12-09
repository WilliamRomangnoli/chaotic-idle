extends Node2D
const RING = preload("res://combat/vfx/elements/neutral/megaroar/ring.png")
const SPIKE = preload("res://combat/vfx/elements/neutral/megaroar/ring_spike.png")
const ROCK = preload("res://combat/vfx/earth/rock_wave_v2/pedrinha_03.png")
const CRACK = preload("res://combat/vfx/earth/rock_wave_v2/rachadura.png")
const DUST = preload("res://combat/vfx/earth/rock_wave_v2/poeira_03.png")
const ASH = preload("res://combat/vfx/elements/earth/ash_torrent/rock2.png")
const LION = preload("res://combat/vfx/elements/neutral/megaroar/lion_spirit.png")
const REACH := 280.0
const PREP := 0.45
const TRAVEL := 0.65
const RESIDUAL := 15.0
var age := 0.0
var light: PointLight2D
var complete := false
var ground: Node2D
var spirit: Sprite2D
var pressure: ColorRect
var pressure_material: ShaderMaterial
var pieces: Array[Dictionary] = []
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground = Node2D.new()
	ground.z_as_relative = false
	ground.z_index = -1
	add_child(ground)
	spirit = Sprite2D.new()
	spirit.texture = LION
	spirit.hframes = 4
	spirit.vframes = 4
	spirit.position = Vector2(0.0, -86.0)
	spirit.scale = Vector2.ONE * 2.6
	spirit.z_as_relative = false
	spirit.z_index = -1
	spirit.modulate.a = 0.0
	add_child(spirit)
	pressure = ColorRect.new()
	pressure.position = Vector2(-REACH, -REACH)
	pressure.size = Vector2.ONE * REACH * 2.0
	pressure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pressure.z_index = -1
	pressure_material = ShaderMaterial.new()
	pressure_material.shader = preload("res://combat/vfx/elements/neutral/megaroar/pressure.gdshader")
	pressure.material = pressure_material
	pressure.visible = false
	add_child(pressure)
	light = PointLight2D.new()
	light.texture = preload("res://combat/vfx/elements/neutral/megaroar/roar_light.png")
	light.texture_scale = 2.2
	light.color = Color(1.0, 0.73, 0.36)
	light.energy = 0.0
	light.shadow_enabled = false
	add_child(light)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19781
	var count := 56 if OS.has_feature("web") or OS.has_feature("mobile") else 92
	for i in range(count):
		var a := rng.randf_range(0.0,TAU)
		var r := sqrt(rng.randf()) * REACH
		var pos := Vector2.from_angle(a)*r
		var size := rng.randf_range(18.0,38.0)
		var crack := Sprite2D.new()
		crack.texture = CRACK
		crack.position = pos
		crack.rotation = a
		crack.scale = Vector2.ONE * (size*3.6/float(CRACK.get_width()))
		crack.modulate = Color(0.95,0.88,0.78,0.0)
		ground.add_child(crack)
		pieces.append({"pos":pos,"time":PREP+r/REACH*TRAVEL,"size":size,"angle":a,"crack":crack,"rock":ROCK if i%3 else ASH,"spin":rng.randf_range(-1.5,1.5),"tone":rng.randf_range(0.72,0.95)})
func _process(delta: float) -> void:
	age += delta
	spirit.frame = clampi(int(age / 1.30 * 16.0), 0, 15)
	spirit.modulate.a = 0.40 * clampf(age / 0.22, 0.0, 1.0) * clampf((1.30-age)/0.40, 0.0, 1.0)
	spirit.visible = age < 1.30
	var wave := clampf((age-PREP)/TRAVEL,0.0,1.0)
	pressure.visible = age >= PREP and age < PREP+TRAVEL and not OS.has_feature("web") and not OS.has_feature("mobile")
	pressure_material.set_shader_parameter("progress",wave)
	pressure_material.set_shader_parameter("strength",sin(wave*PI))
	light.energy = 0.55 * sin(clampf(age / PREP, 0.0, 1.0) * PI * 0.5) if age < PREP else 1.15 * exp(-5.0 * (age-PREP))
	light.visible = age < PREP+TRAVEL+0.5
	complete = age >= PREP+TRAVEL+RESIDUAL
	var fade := clampf((PREP+TRAVEL+RESIDUAL-age)/3.0,0.0,1.0)
	for p in pieces:
		var crack: Sprite2D = p.crack
		var reveal := smoothstep(0.0, 0.18, age-float(p.time))
		crack.modulate.a = reveal * fade * float(p.tone) * 0.86
	queue_redraw()
func _draw() -> void:
	if age < PREP:
		var q := age/PREP
		for i in range(3):
			draw_arc(Vector2.ZERO,18.0+q*28.0+float(i)*8.0,0,TAU,64,Color(1.0,0.72,0.24,q*0.5),2.0,true)
	for i in range(3):
		var t := (age-PREP-float(i)*0.10)/TRAVEL
		if t < 0.0 or t > 1.0: continue
		var r := maxf(5.0,REACH*t)
		var glow := sin(t*PI)*0.18
		for j in range(3):
			draw_arc(Vector2.ZERO,r+float(j)*4.0,0,TAU,100,Color(1.0,0.66,0.24,glow/float(j+1)),5.0,true)
		var alpha := smoothstep(0.0,0.09,t) * smoothstep(0.0,0.22,1.0-t)
		var tex: Texture2D = SPIKE if i==0 else RING
		draw_texture_rect(tex,Rect2(Vector2(-r,-r),Vector2(r*2.0,r*2.0)),false,Color(1.0,0.92,0.75,alpha))
		draw_arc(Vector2.ZERO,r,0,TAU,100,Color(1.0,0.83,0.48,alpha*0.85),3.5,true)
	var fade := clampf((PREP+TRAVEL+RESIDUAL-age)/3.0,0.0,1.0)
	for p in pieces:
		var t := age-float(p.time)
		if t < 0.0: continue
		var pos: Vector2 = p.pos
		var size: float = p.size
		var u := clampf(t/0.65,0.0,1.0)
		var h := sin(u*PI)*size*1.6
		var at := pos+Vector2.from_angle(float(p.angle))*u*12.0
		draw_set_transform(at,0.0,Vector2(1.0,0.45))
		draw_circle(Vector2.ZERO,size*0.32,Color(0.05,0.04,0.03,0.3*fade*(1.0-0.55*sin(u*PI))))
		draw_set_transform(Vector2.ZERO)
		var rock: Texture2D = p.rock
		draw_set_transform(at-Vector2(0.0,h),float(p.spin)*u)
		draw_texture_rect(rock,Rect2(-Vector2.ONE*size/2.0,Vector2.ONE*size),false,Color(0.85,0.80,0.72,fade))
		draw_set_transform(Vector2.ZERO)
		if t < 0.24:
			var spark := (1.0-t/0.24)*0.65
			draw_line(pos, pos+Vector2.from_angle(float(p.angle))*size*0.65, Color(1.0,0.82,0.43,spark),2.0,true)
		if t < 1.4:
			var d := size*(1.0+t*1.6)
			draw_texture_rect(DUST,Rect2(pos-Vector2(d/2.0,d/2.0+t*10.0),Vector2.ONE*d),false,Color(0.9,0.83,0.72,smoothstep(0.0,0.12,t)*smoothstep(0.0,0.8,1.4-t)*0.65))
