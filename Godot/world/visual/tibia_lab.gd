extends Node2D
const DIM = preload("res://world/visual/tibia_dimensions.gd")
const ATLAS = preload("res://world/visual/tibia_lab_atlas.png")
const SIZE := 4096
var actor: CharacterBody2D
var sprite: Sprite2D
var camera: Camera2D
var frames: Array[Texture2D] = []
var clock := 0.0
var moving := false
func region(rect: Rect2) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = ATLAS
	tex.region = rect
	tex.filter_clip = true
	return tex
func _ready() -> void:
	CombatCreature._ensure_actions()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = true
	var world := preload("res://world/visual/rebuild_remastered/ground.gd").new()
	add_child(world)
	var scenery := preload("res://world/visual/rebuild_remastered/scenery.gd").new()
	add_child(scenery)
	var water := preload("res://world/visual/rebuild_remastered/water.gd").new()
	add_child(water)
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.98,1.0,0.96)
	add_child(ambient)
	actor = CharacterBody2D.new()
	actor.position = Vector2(2048, 3955)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	actor.add_child(shape)
	add_child(actor)
	var shadow := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(24):
		var a := TAU * i / 24.0
		points.append(Vector2(cos(a)*14,sin(a)*5))
	shadow.polygon = points
	shadow.color = Color(0,0,0,0.35)
	actor.add_child(shadow)
	sprite = Sprite2D.new()
	for i in range(8): frames.append(load("res://creatures/maxxor/animation_v2/walk/%02d.png" % i) as Texture2D)
	sprite.texture = preload("res://creatures/maxxor/animation_v2/idle/00.png")
	sprite.scale = Vector2.ONE * 0.61
	sprite.offset = Vector2(0,-54)
	actor.add_child(sprite)
	camera = Camera2D.new()
	camera.zoom = Vector2.ONE
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = SIZE
	camera.limit_bottom = SIZE
	actor.add_child(camera)
	camera.make_current()
	var ui := CanvasLayer.new()
	add_child(ui)
	var label := Label.new()
	label.position = Vector2(12,12)
	label.text = "CORDAC REBUILD V1.8.6 - AGUA E ILUMINACAO (PREVIEW) | WASD / setas | ESC voltar | Espaço: teste VFX"
	label.add_theme_color_override("font_outline_color",Color.BLACK)
	label.add_theme_constant_override("outline_size",5)
	ui.add_child(label)
func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left","move_right","move_up","move_down")
	actor.velocity = dir * 110.0
	actor.move_and_slide()
	actor.position = actor.position.clamp(Vector2(8,8), Vector2(SIZE-8,SIZE-8))
	if dir.x != 0: sprite.flip_h = dir.x < 0
	clock += delta
	sprite.texture = frames[int(clock*8.0)%frames.size()] if dir != Vector2.ZERO else preload("res://creatures/maxxor/animation_v2/idle/00.png")
	if Input.is_action_just_pressed("jump"):
		var fx := preload("res://world/visual/tibia_lab_fx.gd").new()
		fx.position = actor.position
		add_child(fx)
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")
