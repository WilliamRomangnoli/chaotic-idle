extends Node2D
const MAPS = preload("res://modes/exploration/travel/map_registry.gd")
const HUMAN = preload("res://modes/exploration/player/human_avatar.gd")
const CONTROLS = preload("res://modes/exploration/controls/exploration_controls.gd")
const COMBAT = preload("res://creatures/shared/combat_creature.gd")
var active := {}
var world: Node2D
var avatar
var camera: Camera2D
var tileset: TileSet
var debug_overlay: Node2D
var chunk_timer := 0.0
var current := "forest_of_life"
var map_script
var ui: CanvasLayer
var title: Label
var controls
var portal: PanelContainer
var fade: ColorRect
var busy := false
var action_button: Button
var action_hint: Label

func _ready() -> void:
	COMBAT._ensure_actions()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar = HUMAN.new()
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	avatar.add_child(camera)
	_load_map(current)
	ui = CanvasLayer.new()
	add_child(ui)
	var back := Button.new()
	back.text = "MENU"
	back.position = Vector2(12,12)
	back.custom_minimum_size = Vector2(100,40)
	back.pressed.connect(_back)
	ui.add_child(back)
	title = Label.new()
	title.position = Vector2(126,20)
	ui.add_child(title)
	_update_title()
	var travel := Button.new()
	travel.text = "PORTAL [E]"
	travel.position = Vector2(790,12)
	travel.custom_minimum_size = Vector2(150,40)
	travel.pressed.connect(_action)
	action_button = travel
	action_hint = Label.new()
	action_hint.position = Vector2(12, 62)
	ui.add_child(action_hint)
	ui.add_child(travel)
	if PlayerSession.is_touch_device():
		controls = CONTROLS.new()
		controls.avatar = avatar
		controls.action_requested.connect(_action)
		ui.add_child(controls)
	fade = ColorRect.new()
	fade.color = Color(0,0,0,0)
	fade.size = get_viewport_rect().size
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)

func _load_map(key: String, arrival: Vector2 = Vector2(-1, -1)) -> void:
	if is_instance_valid(debug_overlay):
		debug_overlay.queue_free()
		debug_overlay = null
	if is_instance_valid(world):
		avatar.get_parent().remove_child(avatar)
		remove_child(world)
		world.queue_free()
	active.clear()
	current = key
	map_script = MAPS.map_script(key)
	map_script.reset_trees()
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	avatar.map_script = map_script
	avatar.avoid_abyss = key == "cordac_falls"
	avatar.position = map_script.source.chegada if MAPS.EXTRA.has(key) else MAPS.spawn(key)
	if arrival.x >= 0.0:
		avatar.position = arrival
	avatar.jump_time = 0.0
	tileset = map_script.make_tileset()
	map_script.update_chunks(world, active, avatar.position, tileset)
	# Cordac cria um nó interno com y-sort; o avatar deve compartilhar esse nó.
	var parent: Node2D = world
	if key == "cordac_falls":
		parent = active[Vector2i(-99,-99)][0]
	parent.add_child(avatar)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(map_script.SIZE.x)
	camera.limit_bottom = int(map_script.SIZE.y)
	camera.make_current()
	camera.reset_smoothing()
	chunk_timer = 0.0

func _update_title() -> void:
	title.text = MAPS.title(current).to_upper() + " | EXPLORAÇÃO"

func _process(delta: float) -> void:
	if busy:
		return
	var link := MAPS.nearby_link(current, avatar.position)
	if is_instance_valid(action_button):
		action_button.text = "AÇÃO [E]" if not link.is_empty() else "PORTAL [E]"
	if is_instance_valid(action_hint):
		action_hint.text = str(link.get("label", ""))
	chunk_timer += delta
	if chunk_timer >= 0.15:
		chunk_timer = 0.0
		map_script.update_chunks(world, active, avatar.position, tileset)

func _lock(value: bool) -> void:
	avatar.movement_locked = value
	if is_instance_valid(controls):
		controls._reset()
		controls.blocked = value

func _action() -> void:
	if busy or is_instance_valid(portal):
		return
	var link := MAPS.nearby_link(current, avatar.position)
	if not link.is_empty():
		_travel(str(link.to), link.arrival)
	else:
		_open_portal()

func _open_portal() -> void:
	if busy or is_instance_valid(portal):
		return
	_lock(true)
	portal = PanelContainer.new()
	portal.position = Vector2(280,60)
	portal.custom_minimum_size = Vector2(400,420)
	ui.add_child(portal)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	portal.add_child(box)
	var heading := Label.new()
	heading.text = "PORTAL ENTRE MUNDOS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var destinations := VBoxContainer.new()
	destinations.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(destinations)
	for key in MAPS.DESTINATIONS:
		var b := Button.new()
		b.text = MAPS.title(key) + (" (atual)" if key == current else "")
		b.disabled = key == current
		b.custom_minimum_size.y = 42
		b.pressed.connect(_travel.bind(key))
		destinations.add_child(b)
	var close := Button.new()
	close.text = "Cancelar"
	close.pressed.connect(_close_portal)
	box.add_child(close)

func _close_portal() -> void:
	if is_instance_valid(portal):
		portal.hide()
		portal.queue_free()
		portal = null
	if not busy:
		_lock(false)

func _travel(key: String, arrival: Vector2 = Vector2(-1, -1)) -> void:
	if busy or key == current or (not key in MAPS.DESTINATIONS and not MAPS.HUMAN_LINKS.has(key)):
		return
	busy = true
	_close_portal()
	_lock(true)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.25)
	await tween.finished
	_load_map(key, arrival)
	_update_title()
	var reveal := create_tween()
	reveal.tween_property(fade, "color:a", 0.0, 0.25)
	await reveal.finished
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false
	_lock(false)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if busy:
			return
		if event.keycode == KEY_ESCAPE:
			if is_instance_valid(portal):
				_close_portal()
			else:
				_back()
		elif event.keycode == KEY_E:
			_action()
		elif event.keycode == KEY_F7 and current == "forest_of_life":
			if not is_instance_valid(debug_overlay):
				debug_overlay = preload("res://world/locations/forest_of_life/collision_debug.gd").new()
				add_child(debug_overlay)
			else:
				debug_overlay.visible = not debug_overlay.visible

func _back() -> void:
	if not busy:
		get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")
