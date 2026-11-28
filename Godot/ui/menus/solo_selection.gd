extends Control

const NAMES = ["MAXXOR", "FRAFDO"]
const CYAN = Color(0.15, 0.85, 0.94)
var portraits: Array[AtlasTexture] = []
var slots: Array[Button] = []
var preview: TextureRect
var creature_name: Label
var selected: int = 0
var leaving: bool = false

func _ready() -> void:
	var navigation := preload("res://core/back_navigation.gd").new()
	navigation.destination = "res://ui/menus/main_menu.tscn"
	add_child(navigation)
	portraits.append(_atlas(preload("res://creatures/maxxor/maxxor_sheet.png"), Rect2(0, 0, 192, 128)))
	portraits.append(_atlas(preload("res://creatures/frafdo/frafdo_sheet.png"), Rect2(0, 512, 192, 128)))
	var bg := ColorRect.new()
	bg.color = Color(0.018, 0.028, 0.052)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.025, 0.045, 0.075), CYAN, 2, 18))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	_label(column, "CHAOTIC IDLE", 34, CYAN)
	_label(column, "SELECIONE SUA CRIATURA", 23, Color.WHITE)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)
	var left := _button("◀", Vector2(38, 48))
	body.add_child(left)
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.pressed.connect(func(): _choose(selected - 1))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in range(10):
		var slot := _button("", Vector2(82, 82))
		grid.add_child(slot)
		slots.append(slot)
		if i < portraits.size():
			var pic := _picture(portraits[i])
			slot.add_child(pic)
			pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			pic.offset_left = 4
			pic.offset_right = -4
			pic.offset_top = 4
			pic.offset_bottom = -4
			slot.tooltip_text = NAMES[i]
			slot.pressed.connect(_choose.bind(i))
		else:
			slot.disabled = true
			slot.tooltip_text = "Em breve"
	var right := _button("▶", Vector2(38, 48))
	body.add_child(right)
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.pressed.connect(func(): _choose(selected + 1))
	var preview_panel := PanelContainer.new()
	preview_panel.custom_minimum_size = Vector2(210, 220)
	preview_panel.add_theme_stylebox_override("panel", _style(Color(0.02, 0.065, 0.10), CYAN, 2, 8))
	body.add_child(preview_panel)
	var details := VBoxContainer.new()
	preview_panel.add_child(details)
	preview = _picture(portraits[0])
	preview.custom_minimum_size = Vector2(190, 170)
	details.add_child(preview)
	creature_name = _label(details, "", 24, Color.WHITE)
	var confirm := _button("CONFIRMAR", Vector2(300, 52))
	confirm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(confirm)
	confirm.pressed.connect(_confirm)
	_label(column, "← / →  Selecionar     ENTER  Confirmar     ESC  Voltar", 14, Color(0.65, 0.75, 0.82))
	_choose(1 if PlayerSession.selected_creature == "FRAFDO" else 0)

func _atlas(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	return atlas

func _picture(texture: Texture2D) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = texture
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic

func _style(fill: Color, border: Color, width: int, margin: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(5)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style

func _button(value: String, minimum: Vector2) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = minimum
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", _style(Color(0.04, 0.16, 0.22), CYAN, 2))
	button.add_theme_stylebox_override("hover", _style(Color(0.08, 0.25, 0.32), CYAN, 2))
	button.add_theme_stylebox_override("pressed", _style(Color(0.12, 0.35, 0.40), CYAN, 2))
	button.add_theme_stylebox_override("disabled", _style(Color(0.035, 0.045, 0.07), Color(0.24, 0.28, 0.37), 2))
	return button

func _label(parent: Container, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _choose(index: int) -> void:
	selected = posmod(index, portraits.size())
	preview.texture = portraits[selected]
	creature_name.text = NAMES[selected]
	for i in range(portraits.size()):
		var active: bool = i == selected
		slots[i].add_theme_stylebox_override("normal", _style(Color(0.045, 0.11, 0.16), CYAN if active else Color(0.35, 0.39, 0.48), 4 if active else 2))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("ui_left"):
		_choose(selected - 1)
	elif event.is_action_pressed("ui_right"):
		_choose(selected + 1)
	elif event.is_action_pressed("ui_accept"):
		_confirm()
	else:
		return
	get_viewport().set_input_as_handled()

func _confirm() -> void:
	if leaving:
		return
	leaving = true
	PlayerSession.selected_creature = NAMES[selected]
	if get_tree().change_scene_to_file("res://modes/training/solo_training.tscn") != OK:
		leaving = false
