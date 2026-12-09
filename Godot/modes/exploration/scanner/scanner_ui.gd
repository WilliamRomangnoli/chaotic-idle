extends Control
signal closed
signal section_requested(section: String)
signal code_issued
signal scan_saved(target_id: String)
var page := "menu"
var target: Dictionary = {}
var scanning := false
var history_open := false
const DEVICE = preload("res://modes/exploration/scanner/assets/scanner.png")
var state
var story_allowed := false
var device: TextureRect
var screen: VBoxContainer
var feedback: Label
var entry: LineEdit
var radar: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.65)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	device = TextureRect.new()
	device.texture = DEVICE
	device.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	device.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(device)
	screen = VBoxContainer.new()
	screen.position = Vector2(36, 64)
	screen.size = Vector2(188, 268)
	screen.add_theme_constant_override("separation", 5)
	device.add_child(screen)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_render()
	device.modulate.a = 0.0
	create_tween().tween_property(device, "modulate:a", 1.0, 0.25)

func _layout() -> void:
	var viewport_size := get_viewport_rect().size
	var k := minf(viewport_size.y * 0.94 / 432.0, viewport_size.x * 0.9 / 260.0)
	device.size = Vector2(260, 432)
	device.scale = Vector2.ONE * k
	device.position = (viewport_size - device.size * k) / 2.0

func _label(value: String, font_size: int = 12) -> Label:
	var l := Label.new()
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color("#9dd9c5"))
	screen.add_child(l)
	return l

func _button(value: String, action: Callable) -> void:
	var b := Button.new()
	b.text = value
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(action)
	screen.add_child(b)

func _render() -> void:
	for child in screen.get_children():
		screen.remove_child(child)
		child.queue_free()
	_label("SCANNER CHAOTIC", 14)
	if page == "menu":
		_label("ONLINE")
		_button("Scanner", _show_scan)
		for section in ["Deck Builder", "Inventário", "Portais", "Missões", "Idle"]:
			_button(section, func(): section_requested.emit(section))
		_button("Fechar [K / ESC]", func(): closed.emit())
		return
	_label("RADAR DE PERIM")
	radar = Radar.new()
	radar.custom_minimum_size = Vector2(188, 105)
	screen.add_child(radar)
	if not target.is_empty():
		_label(str(target.name) + (" — registrado" if state.scans.has(target.id) else " — ao alcance"))
		_button("Confirmar carta" if state.scans.has(target.id) else "Escanear", _scan)
	else:
		_label("Nenhum alvo ao alcance.")
	_button("Histórico (%d)" % state.scans.size(), _history)
	_button("Voltar", _show_menu)

func _show_scan() -> void:
	page = "scan"
	_render()

func _show_menu() -> void:
	page = "menu"
	_render()

func _scan() -> void:
	if scanning or target.is_empty() :
		return
	scanning = true
	for child in screen.get_children():
		if child is Button:
			child.disabled = true
	var progress := ProgressBar.new()
	progress.custom_minimum_size.y = 16
	progress.max_value = 1.0
	progress.show_percentage = false
	screen.add_child(progress)
	var tween := create_tween()
	tween.tween_property(progress, "value", 1.0, 2.0)
	await tween.finished
	if not is_inside_tree():
		return
	var result: String = state.register_scan(target)
	scanning = false
	if result.is_empty():
		scan_saved.emit(str(target.id))
	_render()
	if not result.is_empty():
		_label(result)
	else:
		_label("Carta na coleção: " + str(target.name))

func _history() -> void:
	page = "history"
	for child in screen.get_children():
		screen.remove_child(child)
		child.queue_free()
	_label("HISTÓRICO")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(188, 190)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	screen.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for id in state.scans:
		var record: Dictionary = state.scans[id]
		var line := Label.new()
		line.text = str(record.creature) + "\n" + str(record.code)
		line.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		line.add_theme_font_size_override("font_size", 10)
		rows.add_child(line)
	_button("Voltar", _show_scan)
	_button("Fechar", func(): closed.emit())

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_K]:
		get_viewport().set_input_as_handled()
		if scanning:
			return
		if page == "history":
			_show_scan()
		elif page == "scan":
			_show_menu()
		else:
			closed.emit()

class Radar extends Control:
	var angle := 0.0
	func _process(delta: float) -> void:
		angle = fmod(angle + delta * TAU / 5.0, TAU)
		queue_redraw()
	func _draw() -> void:
		var center := size / 2.0
		for radius in [15.0, 30.0, 45.0]:
			draw_arc(center, radius, 0, TAU, 48, Color("#376b60"), 1.0)
		draw_line(center - Vector2(45, 0), center + Vector2(45, 0), Color("#376b60"))
		draw_line(center - Vector2(0, 45), center + Vector2(0, 45), Color("#376b60"))
		draw_line(center, center + Vector2.from_angle(angle) * 45, Color("#9dd9c5"), 2.0)
