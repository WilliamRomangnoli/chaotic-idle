extends "res://core/back_navigation.gd"

signal surrender_requested
var menu: PanelContainer
var surrender_button: Button
var confirm_button: Button
var gear: Button
var available := false

func _ready() -> void:
	layer = 30
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear = _button("⚙", 30)
	root.add_child(gear)
	gear.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	gear.offset_left = -48
	gear.offset_right = -8
	gear.offset_top = 8
	gear.offset_bottom = 48
	gear.tooltip_text = "Menu de partida (ESC)"
	gear.pressed.connect(_toggle)
	menu = PanelContainer.new()
	root.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.offset_left = -230
	menu.offset_right = -8
	menu.offset_top = 54
	menu.offset_bottom = 212
	menu.add_theme_stylebox_override("panel", _style(Color("151c26"), 8))
	var column := VBoxContainer.new()
	menu.add_child(column)
	column.add_theme_constant_override("separation", 5)
	surrender_button = _button("RENDER-SE", 16)
	column.add_child(surrender_button)
	surrender_button.pressed.connect(_ask_surrender)
	confirm_button = _button("CONFIRMAR DERROTA", 14)
	column.add_child(confirm_button)
	confirm_button.pressed.connect(_confirm_surrender)
	var back := _button("VOLTAR AO MENU", 16)
	column.add_child(back)
	back.pressed.connect(go_back)
	set_surrender_available(false)
	close_menu()

func _style(bg: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = Color("c4a361")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, margin)
	return style

func _button(label: String, font_size: int) -> Button:
	var button := Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 40)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("e4c477"))
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _style(Color("28313b") if state == "normal" else Color("414b55"), 2))
	return button

func set_surrender_available(value: bool) -> void:
	available = value
	surrender_button.disabled = not value

func close_menu() -> void:
	menu.hide()
	confirm_button.hide()

func _toggle() -> void:
	if menu.visible:
		close_menu()
	else:
		menu.show()

func _ask_surrender() -> void:
	if available:
		confirm_button.show()

func _confirm_surrender() -> void:
	if available:
		close_menu()
		surrender_requested.emit()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_toggle()

func blocks_touch(point: Vector2) -> bool:
	return visible and (gear.get_global_rect().has_point(point) or (menu.visible and menu.get_global_rect().has_point(point)))
