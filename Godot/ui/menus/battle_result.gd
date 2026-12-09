extends CanvasLayer

var outcome: int = 0
var reason: String = ""
var leaving := false
var training := false
signal rematch_requested
signal exit_requested
var rematch_button: Button
var rematch_status: Label

func _ready() -> void:
	layer = 50
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.025, 0.035, 0.78)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var accent := Color("e9c45b") if outcome >= 0 else Color("e26060")
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	panel.add_theme_stylebox_override("panel", _style(Color("18191e"), accent, 24))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "VICTORY" if outcome == 1 else ("DEFEAT" if outcome == -1 else "DRAW")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 46)
	heading.add_theme_color_override("font_color", accent)
	column.add_child(heading)
	var detail := Label.new()
	match reason:
		"energia": detail.text = "Battle decided by energy"
		"tempo": detail.text = "Time limit reached"
		"desconexão": detail.text = "Opponent disconnected"
		_: detail.text = "Battle completed"
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(detail)
	column.add_child(HSeparator.new())
	rematch_status = Label.new()
	rematch_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(rematch_status)
	rematch_button = _button("RETRY" if training else "REMATCH", Color("594722"))
	column.add_child(rematch_button)
	rematch_button.pressed.connect(_request_rematch)
	if reason == "desconexão":
		unavailable()
	var again := _button("SELECT DECK" if training else "NEW MATCH", Color("26262c"))
	column.add_child(again)
	again.pressed.connect(_leave.bind("res://ui/menus/deck_training_selection.tscn" if training else "res://modes/pvp/pvp_online.tscn"))
	var menu := _button("MAIN MENU", Color("26262c"))
	column.add_child(menu)
	menu.pressed.connect(_leave.bind("res://ui/menus/main_menu.tscn"))

func _style(bg: Color, border: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, margin)
	return style

func _button(label: String, bg: Color) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(0, 52)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_stylebox_override("normal", _style(bg, Color("bca052"), 8))
	button.add_theme_stylebox_override("hover", _style(bg.lightened(0.18), Color("e9c45b"), 8))
	button.add_theme_stylebox_override("pressed", _style(bg.darkened(0.18), Color("e9c45b"), 8))
	return button

func _leave(path: String) -> void:
	if leaving:
		return
	leaving = true
	exit_requested.emit()
	call_deferred("_change", path)

func _change(path: String) -> void:
	if get_tree().change_scene_to_file(path) != OK:
		leaving = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave("res://ui/menus/main_menu.tscn")

func _request_rematch() -> void:
	rematch_button.disabled = true
	rematch_status.text = "Waiting for opponent..."
	rematch_requested.emit()

func opponent_requested() -> void:
	if not rematch_button.disabled:
		rematch_status.text = "Opponent wants a rematch!"

func unavailable() -> void:
	rematch_button.disabled = true
	rematch_status.text = "Rematch unavailable"
