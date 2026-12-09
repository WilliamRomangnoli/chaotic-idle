extends Node2D
const DIM = preload("res://world/visual/tibia_dimensions.gd")
const ATLAS = preload("res://world/visual/tibia_lab_atlas.png")
const SIZE := 8192
const MAP = preload("res://world/locations/cordac_rebuild/map.gd")
var chunks: Dictionary = {}
var tileset: TileSet
var marker: ColorRect
var mini: TextureRect
var camera_box: ReferenceRect
var last_chunk := Vector2i(-1, -1)
var map_label: Label
var actor: CharacterBody2D
var sprite: Sprite2D
var camera: Camera2D
var frames: Array[Texture2D] = []
var run_frames: Array[Texture2D] = []
const SOURCE_GROUND = preload("res://world/visual/cordac_f6_materials.gd")
var source_ground: Node2D
var compare_ground := false
var source_trees: Array[Sprite2D] = []
const FX = preload("res://world/visual/cordac_f6_environment.gd")
var environment: Node2D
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
	tileset = MAP.make_tileset()
	actor = CharacterBody2D.new()
	actor.position = Vector2(4096, 7910)
	if not MAP.allowed(actor.position):
		for y in range(7900, 4000, -16):
			if MAP.allowed(Vector2(4096, y)):
				actor.position = Vector2(4096, y)
				break
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	actor.add_child(shape)
	add_child(actor)
	MAP.update_chunks(self, chunks, actor.position, tileset)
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
	for i in range(8): run_frames.append(load("res://creatures/maxxor/animation_v2/run/%02d.png" % i) as Texture2D)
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
	source_ground = SOURCE_GROUND.new()
	source_ground.z_index = -19
	source_ground.visible = false
	add_child(source_ground)
	_build_source_trees()
	environment = FX.new()
	add_child(environment)
	var ui := CanvasLayer.new()
	add_child(ui)
	var label := Label.new()
	label.position = Vector2(12,12)
	label.text = "CORDAC REBUILD 8192 - DEBUG F6 | WASD / setas | Shift: correr | F7: piso e arvores originais | F8: colisões | F9: mini mapa | ESC voltar"
	label.add_theme_color_override("font_outline_color",Color.BLACK)
	label.add_theme_constant_override("outline_size",5)
	ui.add_child(label)
	mini = TextureRect.new()
	mini.texture = preload("res://world/visual/cordac_f6_minimap.png")
	mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mini.size = Vector2(220, 220)
	mini.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mini.stretch_mode = TextureRect.STRETCH_SCALE
	mini.position = Vector2(12, 42)
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(mini)
	camera_box = ReferenceRect.new()
	camera_box.editor_only = false
	camera_box.border_color = Color(1, 1, 1, 0.8)
	camera_box.border_width = 1.0
	camera_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.add_child(camera_box)
	map_label = Label.new()
	map_label.position = Vector2(0, 222)
	map_label.add_theme_color_override("font_outline_color", Color.BLACK)
	map_label.add_theme_constant_override("outline_size", 4)
	mini.add_child(map_label)
	marker = ColorRect.new()
	marker.color = Color(0.2, 1.0, 0.3)
	marker.size = Vector2(6, 6)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.add_child(marker)
	_update_marker()
func _update_marker() -> void:
	var ratio := mini.size / float(SIZE)
	marker.position = (actor.position * ratio - marker.size * 0.5).clamp(Vector2.ZERO, mini.size - marker.size)
	var extent := (get_viewport_rect().size / camera.zoom).min(Vector2.ONE * SIZE)
	var origin := (camera.get_screen_center_position() - extent * 0.5).clamp(Vector2.ZERO, Vector2.ONE * SIZE - extent)
	camera_box.position = origin * ratio
	camera_box.size = extent * ratio
	map_label.text = "%d, %d%s" % [int(actor.position.x), int(actor.position.y), " | piso teste" if compare_ground else ""]
func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left","move_right","move_up","move_down")
	var running := Input.is_physical_key_pressed(KEY_SHIFT) and dir != Vector2.ZERO
	actor.velocity = dir * (220.0 if running else 110.0)
	actor.position = _safe_step(actor.position, actor.velocity * delta)
	environment.call("set_focus", actor.position)
	actor.position = actor.position.clamp(Vector2(8,8), Vector2(SIZE-8,SIZE-8))
	var current_chunk := Vector2i(actor.position / 512.0)
	if current_chunk != last_chunk:
		MAP.update_chunks(self, chunks, actor.position, tileset)
		last_chunk = current_chunk
	_update_marker()
	if dir.x != 0: sprite.flip_h = dir.x < 0
	clock += delta
	if running:
		sprite.texture = run_frames[int(clock * 12.0) % run_frames.size()]
	elif dir != Vector2.ZERO:
		sprite.texture = frames[int(clock * 8.0) % frames.size()]
	else:
		sprite.texture = preload("res://creatures/maxxor/animation_v2/idle/00.png")
	if compare_ground:
		source_ground.call("set_focus", actor.position)
		for tree in source_trees:
			var behind := actor.position.y < tree.position.y and absf(actor.position.x - tree.position.x) < tree.scale.x * tree.texture.get_width() * 0.35 and actor.position.y > tree.position.y - tree.scale.y * tree.texture.get_height() * 0.85
			tree.modulate.a = move_toward(tree.modulate.a, 0.45 if behind else 1.0, delta * 4.0)
	if Input.is_action_just_pressed("jump"):
		var fx := preload("res://world/visual/tibia_lab_fx.gd").new()
		fx.position = actor.position
		add_child(fx)
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		mini.visible = not mini.visible and not compare_ground
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		environment.call("toggle_collision")
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7:
		compare_ground = not compare_ground
		source_ground.visible = compare_ground
		environment.visible = not compare_ground
		for tree in source_trees:
			tree.visible = compare_ground
		mini.visible = not compare_ground
		mini.modulate = Color(0.75, 0.75, 0.75) if compare_ground else Color.WHITE
		if compare_ground:
			source_ground.call("set_focus", actor.position)
		get_viewport().set_input_as_handled()

func _foot_allowed(p: Vector2) -> bool:
	return MAP.allowed(p) and MAP.allowed(p + Vector2(5,0)) and MAP.allowed(p - Vector2(5,0)) and MAP.allowed(p + Vector2(0,4)) and MAP.allowed(p - Vector2(0,4))

func _safe_step(p: Vector2, motion: Vector2) -> Vector2:
	if not _foot_allowed(p):
		return MAP.step(p, motion)
	var count := maxi(1, ceili(motion.length() / 4.0))
	var d := motion / float(count)
	for i in range(count):
		if _foot_allowed(p + d):
			p += d
		else:
			if _foot_allowed(p + Vector2(d.x,0)): p.x += d.x
			if _foot_allowed(p + Vector2(0,d.y)): p.y += d.y
	return p

# Original Flutter landmark coordinates; comparison only, not baked into gameplay.
func _build_source_trees() -> void:
	var entries := [Vector4(3810,8010,336,16), Vector4(4375,8015,418,19), Vector4(1975,5650,355,16), Vector4(6860,6170,365,16), Vector4(1870,3700,410,17), Vector4(6550,4730,418,18), Vector4(2660,6790,416,19), Vector4(5740,4750,420,20)]
	for data in entries:
		var tree := Sprite2D.new()
		tree.texture = load("res://world/visual/cordac_f6_source/tree_%d.png" % int(data.w)) as Texture2D
		tree.position = Vector2(data.x, data.y)
		tree.centered = false
		tree.offset = Vector2(-0.5, -0.92) * Vector2(tree.texture.get_size())
		tree.scale = Vector2.ONE * data.z / float(tree.texture.get_width())
		tree.visible = false
		add_child(tree)
		source_trees.append(tree)
