extends CanvasLayer

var destination: String
var leaving := false

func _ready() -> void:
	layer = 30
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var button := Button.new()
	root.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	button.offset_left = -70
	button.offset_right = -12
	button.offset_top = 12
	button.offset_bottom = 60
	button.text = "←"
	button.tooltip_text = "Voltar (ESC)"
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", Color(0.95, 0.83, 0.59))
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.04, 0.12, 0.18, 0.94) if state == "normal" else Color(0.08, 0.26, 0.34)
		style.border_color = Color(0.27, 0.80, 0.92)
		style.set_border_width_all(2)
		style.set_corner_radius_all(12)
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(go_back)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		go_back()

func go_back() -> void:
	if leaving:
		return
	leaving = true
	call_deferred("_change_scene")

func _change_scene() -> void:
	if get_tree().change_scene_to_file(destination) != OK:
		leaving = false
