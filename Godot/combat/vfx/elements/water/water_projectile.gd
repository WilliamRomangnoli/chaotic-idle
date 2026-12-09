extends Node2D
const QUALITY = preload("res://combat/vfx/elements/water/water_quality.gd")
const ATLAS = preload("res://combat/vfx/elements/water/water_atlas.gd")
const TRAIL = preload("res://combat/vfx/elements/water/water_trail.gd")
const REFRACTION = preload("res://combat/vfx/elements/water/shaders/water_refraction.gdshader")
var age := 0.0
var height := 16.0
var heading := Vector2.RIGHT
var trail: Node2D
var lens: ColorRect
var glow: PointLight2D
var shadow: Node2D
var idle_time := 0.0
func _process(delta: float) -> void:
	idle_time += delta
	if idle_time > 2.0: queue_free()
func _ready() -> void:
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow = Node2D.new()
	shadow.z_as_relative = false
	shadow.z_index = 0
	shadow.draw.connect(_draw_shadow)
	add_child(shadow)
	trail = TRAIL.new()
	add_child(trail)
	trail.z_index = -1
	if QUALITY.expensive():
		lens = ColorRect.new()
		lens.size = Vector2(58,58)
		lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lens.z_index = -1
		var mat := ShaderMaterial.new()
		mat.shader = REFRACTION
		lens.material = mat
		add_child(lens)
		glow = PointLight2D.new()
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		var tex := GradientTexture2D.new()
		tex.gradient = gradient
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5,0.5)
		tex.fill_to = Vector2(1.0,0.5)
		glow.texture = tex
		glow.color = Color(0.45,0.8,1.0)
		add_child(glow)
func update_pose(ground: Vector2, direction: Vector2, progress: float, delta: float) -> void:
	idle_time = 0.0
	global_position = ground
	heading = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	age += delta
	height = 14.0 + sin(clampf(progress,0.0,1.0)*PI)*12.0
	var center := Vector2(0,-height)
	trail.sample(to_global(center),heading,delta)
	if is_instance_valid(lens): lens.position = center-lens.size*0.5
	if is_instance_valid(glow):
		glow.position = center
		glow.energy = 0.32+sin(age*11.0)*0.06
	shadow.queue_redraw()
	queue_redraw()
func _draw_shadow() -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var a := TAU*i/24.0
		points.append(Vector2(cos(a)*19.0,sin(a)*8.0)*(1.0+height/100.0))
	shadow.draw_colored_polygon(points,Color(0.04,0.09,0.13,0.22))
func _draw() -> void:
	var center := Vector2(0,-height)
	var phase := fmod(age*16.0/24.0,1.0)
	draw_set_transform(center,heading.angle())
	ATLAS.paint(self,"orb",Vector2.ZERO,Vector2(68,68),phase,Color(1,1,1,0.94))
	ATLAS.paint(self,"bubbles",Vector2(-10,-5),Vector2(24,24),fmod(age*2.0,1.0),Color(0.9,1,1,0.45))
	draw_set_transform(Vector2.ZERO)
	var shimmer := Vector2(-7+sin(age*8.0)*4,-8)
	draw_arc(center+shimmer,9.0,3.7,5.0,8,Color(0.85,0.98,1.0,0.45),1.0,true)
