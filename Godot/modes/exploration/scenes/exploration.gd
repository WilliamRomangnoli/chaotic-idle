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
const NPCS = preload("res://modes/exploration/npcs/npc_manager.gd")
var npc_manager
var dialogue: PanelContainer
var dialogue_index := 0
var dialogue_lines: Array = []
var dialogue_quest_id := ""
var dialogue_quest_action := ""
var dialogue_npc_id := ""
var dialogue_text: Label
var dialogue_next: Button
const QUESTS = preload("res://modes/exploration/quests/quest_manager.gd")
var quests = QUESTS.new()
var quests_ready := false
var journal: PanelContainer
var journal_button: Button
var quest_tracker: Label
var quest_ui_signature := ""
var journal_rows: VBoxContainer
var journal_filter := "active"
var npc_names: Dictionary = {}

const SCANNER_STATE = preload("res://modes/exploration/scanner/scanner_manager.gd")
const SCANNER_UI = preload("res://modes/exploration/scanner/scanner_ui.gd")
var scanner_state = SCANNER_STATE.new()
var scanner_panel: Control
var scanner_child
var scanner_return := false
const DECK_SCENE = preload("res://ui/menus/deck_builder.tscn")
const INVENTORY = preload("res://core/collection/inventory_manager.gd")
var scan_target: Dictionary = {}
var scan_position := Vector2.ZERO

const IDLE = preload("res://modes/exploration/idle/idle_manager.gd")
const IDLE_UI = preload("res://modes/exploration/idle/idle_ui.gd")
var idle = IDLE.new()
const CLOCK = preload("res://modes/exploration/world_life/relogio.gd")
const SNOW = preload("res://modes/exploration/world_life/neve_caindo.gd")
const CLOUDS = preload("res://modes/exploration/world_life/sombra_das_nuvens.gd")
var clock_label: Label
var night_layer: CanvasLayer
var night_tint: ColorRect

func vista() -> Rect2:
	var inverse := get_viewport().get_canvas_transform().affine_inverse()
	return inverse * get_viewport_rect()

func _setup_clock() -> void:
	night_layer = CanvasLayer.new()
	night_layer.layer = 1
	add_child(night_layer)
	night_tint = ColorRect.new()
	night_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night_layer.add_child(night_tint)
	night_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clock_label = Label.new()
	clock_label.position = Vector2(710, 144)
	clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_label.add_theme_color_override("font_outline_color", Color.BLACK)
	clock_label.add_theme_constant_override("outline_size", 5)
	ui.add_child(clock_label)
	_update_clock()

func _update_clock() -> void:
	if not is_instance_valid(clock_label):
		return
	clock_label.text = CLOCK.texto() + " | " + CLOCK.periodo()
	night_tint.color = CLOCK.tom(current in ["human_school", "human_laboratory", "chaotic_central", "chaotic_upper", "chaotic_dromo"])


func _ready() -> void:
	var profile := PlayerSession.player_name.strip_edges().to_lower()
	idle.setup(profile)
	scanner_state.setup(profile)
	quests_ready = quests.setup(profile)
	if not quests_ready:
		push_warning(quests.last_error)
	COMBAT._ensure_actions()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar = HUMAN.new()
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	avatar.add_child(camera)
	_load_map(current)
	ui = CanvasLayer.new()
	ui.layer = 2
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
	_setup_quest_ui()
	_setup_scanner()
	_setup_clock()
	_refresh_quest_ui(true)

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
	if quests_ready:
		quests.report_event("visit", key)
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
	_setup_scan_target(parent, key)
	npc_manager = null
	if key in ["human_village", "human_school", "human_laboratory"]:
		npc_manager = NPCS.new()
		parent.add_child(npc_manager)
		npc_manager.setup(key, map_script, avatar)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(map_script.SIZE.x)
	camera.limit_bottom = int(map_script.SIZE.y)
	camera.make_current()
	camera.reset_smoothing()
	if key == "glacial_plains" or key == "forest_of_life":
		var weather: Node2D = SNOW.new() if key == "glacial_plains" else CLOUDS.new()
		weather.set("perim", self)
		world.add_child(weather)
	chunk_timer = 0.0

func _update_title() -> void:
	title.text = MAPS.title(current).to_upper() + " | EXPLORAÇÃO"

func _process(delta: float) -> void:
	idle.tick(delta)
	_update_clock()
	_refresh_quest_ui()
	if busy:
		return
	var link := MAPS.nearby_link(current, avatar.position)
	var npc = npc_manager.nearest(avatar.position) if is_instance_valid(npc_manager) else null
	if is_instance_valid(action_button):
		action_button.text = "AÇÃO [E]" if not link.is_empty() or npc != null else "PORTAL [E]"
	if is_instance_valid(action_hint):
		action_hint.text = str(link.get("label", "")) if not link.is_empty() else ("Conversar com " + str(npc.data.nome) if npc != null else "")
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
	if is_instance_valid(scanner_child):
		return
	if is_instance_valid(scanner_panel):
		return
	if is_instance_valid(journal):
		return
	if is_instance_valid(dialogue):
		_next_dialogue()
		return
	if busy or is_instance_valid(portal):
		return
	var link := MAPS.nearby_link(current, avatar.position)
	if not link.is_empty():
		_travel(str(link.to), link.arrival)
	else:
		var npc = npc_manager.nearest(avatar.position) if is_instance_valid(npc_manager) else null
		if npc != null:
			_open_dialogue(npc)
		else:
			_open_portal()

func _open_portal() -> void:
	if busy or is_instance_valid(portal) or is_instance_valid(scanner_child):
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
	close.text = "Voltar ao scanner" if scanner_return else "Cancelar"
	close.pressed.connect(_close_portal)
	box.add_child(close)

func _close_portal() -> void:
	if is_instance_valid(portal):
		portal.hide()
		portal.queue_free()
		portal = null
	if not busy:
		_lock(false)
		if scanner_return:
			scanner_return = false
			_toggle_scanner.call_deferred()

func _travel(key: String, arrival: Vector2 = Vector2(-1, -1)) -> void:
	if busy or key == current or (not key in MAPS.DESTINATIONS and not MAPS.HUMAN_LINKS.has(key)):
		return
	busy = true
	scanner_return = false
	_close_portal()
	_lock(true)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.25)
	await tween.finished
	_load_map(key, arrival)
	if quests_ready and scanner_state.activated:
		quests.report_event("scanner_portal", key)
	_update_title()
	var reveal := create_tween()
	reveal.tween_property(fade, "color:a", 0.0, 0.25)
	await reveal.finished
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false
	_lock(false)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if is_instance_valid(scanner_panel):
			return
		if is_instance_valid(scanner_child):
			if event.keycode == KEY_ESCAPE:
				_close_scanner_child()
			return
		if busy:
			return
		if event.keycode == KEY_K:
			_toggle_scanner()
		elif event.keycode == KEY_ESCAPE:
			if is_instance_valid(journal):
				_close_journal()
			elif is_instance_valid(dialogue):
				_close_dialogue()
			elif is_instance_valid(portal):
				_close_portal()
			else:
				_back()
		elif event.keycode == KEY_J:
			_toggle_journal()
		elif is_instance_valid(journal):
			return
		elif event.keycode == KEY_E:
			_action()
		elif event.keycode == KEY_F8 and OS.is_debug_build() and quests_ready:
			for id in ["test_visit_village", "test_visit_lab"]:
				if quests.status(id) == "ready":
					print("Quest complete: ", id, " ", quests.complete(id))
					break
				if quests.can_start(id):
					print("Quest start: ", id, " ", quests.start(id))
					quests.report_event("visit", current)
					break
		elif event.keycode == KEY_F9 and OS.is_debug_build() and quests_ready:
			print("Quest progress: ", quests.snapshot())
		elif event.keycode == KEY_F7 and current == "forest_of_life":
			if not is_instance_valid(debug_overlay):
				debug_overlay = preload("res://world/locations/forest_of_life/collision_debug.gd").new()
				add_child(debug_overlay)
			else:
				debug_overlay.visible = not debug_overlay.visible

func _open_dialogue(npc) -> void:
	_lock(true)
	npc_manager.talking = npc
	dialogue_index = 0
	dialogue_npc_id = str(npc.data.id)
	dialogue_lines = npc.data.falas.duplicate()
	dialogue_quest_id = ""
	dialogue_quest_action = ""
	if quests_ready:
		quests.report_event("talk", dialogue_npc_id)
		_select_quest_dialogue(dialogue_npc_id)
	dialogue = PanelContainer.new()
	dialogue.position = Vector2(180, 300)
	dialogue.custom_minimum_size = Vector2(600, 170)
	ui.add_child(dialogue)
	var box := VBoxContainer.new()
	dialogue.add_child(box)
	var heading := Label.new()
	heading.text = str(npc.data.nome)
	box.add_child(heading)
	dialogue_text = Label.new()
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.custom_minimum_size = Vector2(560, 75)
	box.add_child(dialogue_text)
	dialogue_next = Button.new()
	dialogue_next.pressed.connect(_next_dialogue)
	box.add_child(dialogue_next)
	var close := Button.new()
	close.text = "Fechar"
	close.pressed.connect(_close_dialogue)
	box.add_child(close)
	_show_dialogue()

func _show_dialogue() -> void:
	var lines: Array = dialogue_lines
	if dialogue_index >= lines.size():
		_close_dialogue()
		return
	dialogue_text.text = str(lines[dialogue_index])
	dialogue_next.text = "Continuar [E]" if dialogue_index + 1 < lines.size() else "Concluir [E]"
	if dialogue_index + 1 == lines.size():
		if dialogue_quest_action == "starter":
			dialogue_next.text = "Receber deck inicial [E]"
		elif dialogue_quest_action == "start":
			dialogue_next.text = "Aceitar missão [E]"
		elif dialogue_quest_action == "complete":
			dialogue_next.text = "Entregar missão [E]"

func _next_dialogue() -> void:
	if not is_instance_valid(dialogue):
		return
	if dialogue_index + 1 >= dialogue_lines.size() and not dialogue_quest_action.is_empty():
		var ok := false
		if dialogue_quest_action == "starter":
			ok = quests.receive_starter()
		elif dialogue_quest_action == "start":
			ok = quests.start(dialogue_quest_id)
			if ok:
				quests.report_event("visit", current)
				if dialogue_quest_id == "story-professor":
					ok = quests.receive_starter()
		elif dialogue_quest_action == "complete":
			ok = quests.complete(dialogue_quest_id)
		dialogue_lines = ["Missão registrada!" if ok else "Não foi possível registrar a missão. Tente novamente."]
		dialogue_quest_action = ""
		dialogue_index = 0
		_show_dialogue()
		return
	dialogue_index += 1
	_show_dialogue()

func _select_quest_dialogue(npc_id: String) -> void:
	# Retomar entrega interrompida sem duplicar cartas.
	if npc_id == "vila-lab" and quests.status("story-professor") in ["active", "ready"]:
		dialogue_quest_id = "story-professor"
		dialogue_quest_action = "starter"
		dialogue_lines = ["Aqui está seu primeiro deck OverWorld!"]
		return
	# Entregas têm prioridade sobre novas ofertas.
	for id in quests.definitions:
		var definition: Dictionary = quests.definitions[id]
		if str(definition.get("turn_in", "")) == npc_id and quests.status(id) == "ready":
			dialogue_quest_id = str(id)
			dialogue_quest_action = "complete"
			dialogue_lines = [str(definition.get("ready", "Objetivos concluídos."))]
			return
	for id in quests.definitions:
		var definition: Dictionary = quests.definitions[id]
		if not definition.get("legacy", false) and str(definition.get("giver", "")) == npc_id and quests.can_start(id):
			dialogue_quest_id = str(id)
			dialogue_quest_action = "start"
			dialogue_lines = [str(definition.get("offer", definition.title))]
			return
	for id in quests.definitions:
		var definition: Dictionary = quests.definitions[id]
		if str(definition.get("giver", "")) == npc_id and quests.status(id) == "active":
			dialogue_lines = [str(definition.get("active", "Missão em andamento."))]
			return

func _close_dialogue() -> void:
	if is_instance_valid(dialogue):
		dialogue.hide()
		dialogue.queue_free()
		dialogue = null
	if is_instance_valid(npc_manager):
		npc_manager.talking = null
	_lock(false)

func _back() -> void:
	if is_instance_valid(scanner_child):
		return
	if is_instance_valid(scanner_panel):
		return
	if is_instance_valid(journal):
		_close_journal()
		return
	if not busy:
		get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")

func _setup_quest_ui() -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://modes/exploration/npcs/catalog.json"))
	if raw is Array:
		for entry in raw:
			npc_names[str(entry.id)] = str(entry.nome)
	journal_button = Button.new()
	journal_button.text = "MISSÕES [J]"
	journal_button.position = Vector2(790, 58)
	journal_button.custom_minimum_size = Vector2(150, 36)
	journal_button.disabled = not quests_ready
	journal_button.pressed.connect(_toggle_journal)
	ui.add_child(journal_button)
	quest_tracker = Label.new()
	quest_tracker.position = Vector2(12, 90)
	quest_tracker.size = Vector2(300, 0)
	quest_tracker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_tracker.add_theme_font_size_override("font_size", 14)
	quest_tracker.add_theme_color_override("font_outline_color", Color.BLACK)
	quest_tracker.add_theme_constant_override("outline_size", 5)
	ui.add_child(quest_tracker)

func _objective_text(objective: Dictionary, counts: Dictionary) -> String:
	var target := str(objective.get("target", ""))
	var kind := str(objective.get("type", ""))
	var needed := int(objective.get("count", 1))
	var count := int(counts.get(str(objective.id), 0))
	var description := kind + ": " + target
	if kind == "talk":
		description = "Conversar com " + str(npc_names.get(target, target))
	elif kind == "visit":
		description = "Visitar " + MAPS.title(target)
	description = str(objective.get("description", description))
	return ("%s %s (%d/%d)" % ["✓" if count >= needed else "•", description, count, needed])

func _quest_marker(npc_id: String) -> String:
	for id in quests.definitions:
		var d: Dictionary = quests.definitions[id]
		if str(d.get("turn_in", "")) == npc_id and quests.status(id) == "ready":
			return "?"
	for id in quests.definitions:
		var d: Dictionary = quests.definitions[id]
		if not d.get("legacy", false) and str(d.get("giver", "")) == npc_id and quests.can_start(id):
			return "!"
	for id in quests.definitions:
		var d: Dictionary = quests.definitions[id]
		if quests.status(id) != "active":
			continue
		for objective in d.objectives:
			var counts: Dictionary = quests.records.get(id, {}).get("counts", {})
			if str(objective.type) == "talk" and str(objective.target) == npc_id and int(counts.get(str(objective.id), 0)) < int(objective.get("count", 1)):
				return "•"
	return ""

func _refresh_quest_ui(force: bool = false) -> void:
	if not quests_ready or not is_instance_valid(quest_tracker):
		return
	var signature := current + JSON.stringify(quests.records)
	if is_instance_valid(npc_manager):
		for actor in npc_manager.actors:
			var node: Node2D = actor.node
			var marker := node.get_node_or_null("QuestMarker") as Label
			if marker == null:
				marker = Label.new()
				marker.name = "QuestMarker"
				marker.position = Vector2(-20, -150)
				marker.size = Vector2(40, 30)
				marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
				marker.add_theme_font_size_override("font_size", 26)
				marker.add_theme_color_override("font_outline_color", Color.BLACK)
				marker.add_theme_constant_override("outline_size", 5)
				node.add_child(marker)
			var symbol := _quest_marker(str(actor.data.id))
			marker.text = symbol
			marker.visible = not symbol.is_empty()
			marker.modulate = Color("#75dfff") if symbol == "•" else Color("#ffdc55")
	if not force and signature == quest_ui_signature:
		return
	quest_ui_signature = signature
	var lines: Array[String] = []
	var active_count := 0
	for id in quests.definitions:
		var d: Dictionary = quests.definitions[id]
		var state: String = quests.status(id)
		if state not in ["active", "ready"]:
			continue
		active_count += 1
		if lines.size() > 0:
			continue
		lines.append(str(d.title))
		if state == "ready":
			lines.append("Entregar: " + str(npc_names.get(str(d.get("turn_in", "")), "objetivos concluídos")))
		else:
			for objective in d.objectives:
				lines.append(_objective_text(objective, quests.records.get(id, {}).get("counts", {})))
	if active_count > 1:
		lines.append("+ %d missão(ões) no diário" % (active_count - 1))
	quest_tracker.text = "\n".join(lines)
	journal_button.text = "MISSÕES [J] (%d)" % active_count
	if is_instance_valid(journal):
		_render_journal()

func _toggle_journal() -> void:
	if is_instance_valid(scanner_child):
		return
	if is_instance_valid(scanner_panel):
		return
	if is_instance_valid(journal):
		_close_journal()
		return
	if busy or not quests_ready or is_instance_valid(dialogue) or is_instance_valid(portal):
		return
	_lock(true)
	journal = PanelContainer.new()
	journal.position = Vector2(180, 75)
	journal.custom_minimum_size = Vector2(600, 360)
	ui.add_child(journal)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	journal.add_child(box)
	var heading := Label.new()
	heading.text = "DIÁRIO DE MISSÕES"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for entry in [["active", "Em andamento"], ["available", "Disponíveis"], ["completed", "Concluídas"]]:
		var tab := Button.new()
		tab.text = entry[1]
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_set_journal_filter.bind(str(entry[0])))
		tabs.add_child(tab)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(580, 245)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	journal_rows = VBoxContainer.new()
	journal_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(journal_rows)
	var close := Button.new()
	close.text = "Voltar ao scanner" if scanner_return else "Fechar [J / ESC]"
	close.pressed.connect(_close_journal)
	box.add_child(close)
	_render_journal()

func _set_journal_filter(value: String) -> void:
	journal_filter = value
	_render_journal()

func _render_journal() -> void:
	if not is_instance_valid(journal_rows):
		return
	for child in journal_rows.get_children():
		journal_rows.remove_child(child)
		child.queue_free()
	var found := false
	for id in quests.definitions:
		var d: Dictionary = quests.definitions[id]
		var state: String = quests.status(id)
		if journal_filter == "active" and state not in ["active", "ready"]:
			continue
		if journal_filter == "completed" and state != "completed":
			continue
		if journal_filter == "available" and (not quests.can_start(id) or not d.has("giver") or d.get("legacy", false)):
			continue
		found = true
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var lines: Array[String] = [str(d.title)]
		if state == "ready":
			lines.append("Pronta para entrega")
		elif state == "completed":
			lines.append("Concluída")
		elif state == "available":
			lines.append("Aceitar com " + str(npc_names.get(str(d.get("giver", "")), "")))
		for objective in d.objectives:
			lines.append(_objective_text(objective, quests.records.get(id, {}).get("counts", {})))
		if d.has("turn_in"):
			lines.append("Entrega: " + str(npc_names.get(str(d.turn_in), str(d.turn_in))))
		label.text = "\n".join(lines)
		journal_rows.add_child(label)
		journal_rows.add_child(HSeparator.new())
	if not found:
		var empty := Label.new()
		empty.text = "Nenhuma missão nesta categoria."
		journal_rows.add_child(empty)

func _close_journal() -> void:
	if is_instance_valid(journal):
		journal.hide()
		journal.queue_free()
		journal = null
		journal_rows = null
		_lock(false)
		if scanner_return:
			scanner_return = false
			_toggle_scanner.call_deferred()

func _setup_scanner() -> void:
	var button := Button.new()
	button.text = "SCANNER [K]"
	button.position = Vector2(790, 100)
	button.custom_minimum_size = Vector2(150, 36)
	button.pressed.connect(_toggle_scanner)
	ui.add_child(button)

func _toggle_scanner() -> void:
	if is_instance_valid(scanner_child):
		return
	if is_instance_valid(scanner_panel):
		_close_scanner()
		return
	if busy or is_instance_valid(journal) or is_instance_valid(dialogue) or is_instance_valid(portal):
		return
	_lock(true)
	scanner_panel = SCANNER_UI.new()
	scanner_panel.state = scanner_state
	if not scan_target.is_empty() and avatar.position.distance_to(scan_position) <= 110.0:
		scanner_panel.target = scan_target.duplicate(true)
	scanner_panel.scan_saved.connect(_scan_event)
	scanner_panel.story_allowed = quests_ready and quests.status("story-code") in ["active", "ready", "completed"]
	scanner_panel.closed.connect(_close_scanner)
	scanner_panel.section_requested.connect(_scanner_section)
	ui.add_child(scanner_panel)
	_scanner_code_event()

func _scanner_code_event() -> void:
	if quests_ready:
		quests.report_event("scanner_code", "obtained")
		if scanner_state.activated:
			quests.report_event("scanner_activation", "activated")

func _close_scanner() -> void:
	_scanner_code_event()
	if is_instance_valid(scanner_panel):
		scanner_panel.hide()
		scanner_panel.set_process_input(false)
		scanner_panel.queue_free()
		scanner_panel = null
	_lock(false)

# Alvos provisórios de exploração, sem IA de combate.
func _setup_scan_target(parent: Node2D, key: String) -> void:
	scan_target = {}
	var targets := {"forest_of_life": "Maxxor", "cordac_falls": "Frafdo"}
	if not targets.has(key):
		return
	scan_position = MAPS.spawn(key) if key == "forest_of_life" else avatar.position
	scan_target = {"id": key + ":" + str(targets[key]).to_lower(), "name": targets[key], "map": key, "card_id": 11 if key == "forest_of_life" else 12}
	if key == "forest_of_life":
		var creature := AnimatedSprite2D.new()
		var frames := SpriteFrames.new()
		frames.set_animation_speed("default", 8.0)
		for i in range(8):
			var texture := load("res://creatures/maxxor/animation_v2/idle/%02d.png" % i) as Texture2D
			if texture != null:
				frames.add_frame("default", texture)
		creature.sprite_frames = frames
		creature.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		creature.position = scan_position
		creature.offset = Vector2(0, -32)
		parent.add_child(creature)
		creature.play("default")
	var marker := Label.new()
	marker.text = "◈ " + str(targets[key]) + " — alvo de scan"
	marker.position = scan_position + Vector2(-75, -64)
	marker.z_index = 5
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_theme_color_override("font_color", Color("#8de5ce"))
	parent.add_child(marker)

func _scan_event(target_id: String) -> void:
	if quests_ready and scanner_state.scans.has(target_id):
		quests.report_event("scan", target_id)
		quests.report_event("scan_creature", str(scanner_state.scans[target_id].creature).to_lower())

func _scanner_section(section: String) -> void:
	if not is_instance_valid(scanner_panel) or is_instance_valid(scanner_child):
		return
	_close_scanner()
	match section:
		"Portais":
			scanner_return = true
			_open_portal()
		"Missões":
			if not quests_ready:
				_toggle_scanner.call_deferred()
				return
			scanner_return = true
			_toggle_journal()
		"Deck Builder":
			_lock(true)
			scanner_child = DECK_SCENE.instantiate()
			scanner_child.return_requested.connect(_close_scanner_child)
			scanner_child.embedded = true
			scanner_child.collection_profile = scanner_state.profile
			scanner_child.sync_error = scanner_state.sync_collection()
			scanner_child.collection_snapshot = preload("res://core/collection/collection_manager.gd").load_collection(scanner_state.profile)
			scanner_child.scan_count = scanner_state.scans.size()
			ui.add_child(scanner_child)
		"Idle":
			_lock(true)
			scanner_child = IDLE_UI.new()
			scanner_child.manager = idle
			scanner_child.map_id = current
			scanner_child.return_requested.connect(_close_scanner_child)
			ui.add_child(scanner_child)
		"Inventário":
			_lock(true)
			scanner_child = ColorRect.new()
			scanner_child.color = Color("#101923")
			ui.add_child(scanner_child)
			scanner_child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var box := VBoxContainer.new()
			scanner_child.add_child(box)
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var back := Button.new()
			back.text = "Voltar ao scanner"
			back.pressed.connect(_close_scanner_child)
			box.add_child(back)
			var heading := Label.new()
			heading.text = "INVENTÁRIO"
			box.add_child(heading)
			var scroll := ScrollContainer.new()
			scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.add_child(scroll)
			var rows := VBoxContainer.new()
			rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(rows)
			var data := INVENTORY.load_inventory(PlayerSession.player_name)
			if data.error != OK or data.items.is_empty():
				var empty := Label.new()
				empty.text = "Inventário vazio." if data.error == OK else "Falha ao carregar inventário."
				rows.add_child(empty)
			else:
				for id in data.items:
					var item := Label.new()
					item.text = "%s × %d" % [str(id), int(data.items[id])]
					rows.add_child(item)

func _close_scanner_child() -> void:
	if is_instance_valid(scanner_child):
		scanner_child.hide()
		scanner_child.queue_free()
		scanner_child = null
	_lock(false)
	_toggle_scanner.call_deferred()
