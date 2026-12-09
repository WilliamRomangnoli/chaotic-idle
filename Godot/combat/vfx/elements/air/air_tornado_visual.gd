extends Node2D
## Visual only: no damage, collision or network authority.
const LIB = "res://combat/vfx/elements/air/library/"
@export var fire_enabled: bool = true
@export var distortion_enabled: bool = true
@export var duration: float = 2.8
@export var visual_scale: float = 1.0
@export var formation_time: float = 0.66
@export var externally_driven: bool = false
var age: float = 0.0
var layers: Dictionary = {}
var low: bool = false
var distortion: ColorRect
var light: PointLight2D
# Fixed particle slots; no particle nodes allocated per frame.
var particle_count: int = 36
var particle_phase := PackedFloat32Array()
var particle_angle := PackedFloat32Array()
@export_enum("Auto", "Low", "High") var quality: int = 0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	low = quality == 1 or (quality == 0 and (OS.has_feature("web") or OS.has_feature("mobile")))
	particle_count = 18 if low else 36
	particle_phase.resize(particle_count)
	particle_angle.resize(particle_count)
	for i in range(particle_count):
		particle_phase[i] = float(i)*0.173
		particle_angle[i] = float(i)*2.399
	_add_layer("base", "air_tornado_base", 24, 20.0, -1)
	_add_layer("body", "air_tornado_body", 32, 24.0, 0)
	_add_layer("fire", "air_fire_spiral", 32, 28.0, 1)
	_add_layer("crest", "air_tornado_crest", 32, 21.0, 2)
	_add_layer("formation", "air_formation", 8, 24.0, 0)
	_add_layer("growth", "air_growth", 8, 24.0, 0)
	_add_layer("collapse", "air_collapse", 16, 24.0, 0)
	_add_layer("dissipation", "air_dissipation", 16, 24.0, 0)
	if distortion_enabled and not low:
		var shader_path := "res://combat/vfx/elements/air/air_distortion.gdshader"
		if ResourceLoader.exists(shader_path):
			var shader := load(shader_path) as Shader
			if shader != null:
				distortion = ColorRect.new()
				distortion.position = Vector2(-100, -200)
				distortion.size = Vector2(200, 210)
				distortion.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var mat := ShaderMaterial.new()
				mat.shader = shader
				distortion.material = mat
				distortion.z_index = -2
				add_child(distortion)
				mat.set_shader_parameter("heat", 1.0 if fire_enabled else 0.0)
	if fire_enabled and not low:
		light = PointLight2D.new()
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1,0.45,0.12,1), Color(1,0.2,0.03,0)])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.width = 128
		tex.height = 128
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5,0.5)
		tex.fill_to = Vector2(1,0.5)
		light.texture = tex
		light.texture_scale = 2.0
		light.color = Color(1,0.55,0.22)
		light.position = Vector2(0,-65)
		add_child(light)
	scale = Vector2.ONE * visual_scale
	_update_visual()

func _add_layer(key: String, file: String, count: int, fps: float, depth: int) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(LIB + file + ".png") as Texture2D
	sprite.hframes = 8
	sprite.vframes = ceili(float(count)/8.0)
	sprite.centered = false
	sprite.position = Vector2(-128,-210)
	sprite.z_index = depth
	add_child(sprite)
	layers[key] = {"sprite":sprite,"count":count,"fps":fps}

func _process(delta: float) -> void:
	if externally_driven:
		return
	age += delta
	if age >= duration + 1.34:
		queue_free()
		return
	_update_visual()

func _update_visual() -> void:
	var active := age >= formation_time and age < duration
	for key in layers:
		var info: Dictionary = layers[key]
		var s: Sprite2D = info.sprite
		var local_time := age
		var show_layer: bool = active and key in ["base","body","fire","crest"]
		if key == "fire":
			show_layer = show_layer and fire_enabled
		elif key == "formation":
			show_layer = age < formation_time * 0.5
		elif key == "growth":
			show_layer = age >= formation_time * 0.5 and age < formation_time
			local_time -= formation_time * 0.5
		elif key == "collapse":
			show_layer = age >= duration and age < duration + 0.67
			local_time -= duration
		elif key == "dissipation":
			show_layer = age >= duration + 0.67
			local_time -= duration + 0.67
		s.visible = show_layer
		if key in ["formation", "growth"]:
			s.frame = clampi(int(local_time / maxf(formation_time * 0.5, 0.001) * int(info.count)), 0, int(info.count)-1)
		else:
			s.frame = posmod(int(maxf(local_time,0.0)*float(info.fps)),int(info.count))
	if distortion != null:
		distortion.visible = active and distortion_enabled
	if light != null:
		light.visible = active and fire_enabled
		light.energy = (0.65 + 0.12*sin(age*19.0)) if active else 0.0
	queue_redraw()

func _draw() -> void:
	var strength := clampf(age/maxf(formation_time,0.001),0.0,1.0) * clampf((duration+0.67-age)/0.67,0.0,1.0)
	if strength <= 0.0:
		return
	draw_set_transform(Vector2.ZERO,0.0,Vector2(1,0.28))
	draw_circle(Vector2.ZERO,48.0*strength,Color(0.08,0.07,0.06,0.18*strength))
	draw_set_transform(Vector2.ZERO)
	for i in range(particle_count):
		var h := fposmod(particle_phase[i]+age*0.48,1.0)
		var angle := particle_angle[i]+age*(5.0+2.0*h)
		var r := lerpf(13.0,92.0,h)*strength
		var pos := Vector2(cos(angle)*r,sin(angle)*r*0.34-h*165.0*strength)
		var c := Color(0.72,0.70,0.64,0.65*strength)
		if fire_enabled and i%3 == 0:
			c = Color(1.0,0.43+0.25*h,0.08,0.9*strength)
		draw_rect(Rect2(pos.round(),Vector2(3,2)),c)

func set_combat_time(t: float, end_time: float) -> void:
	age = t
	duration = end_time
	_update_visual()
