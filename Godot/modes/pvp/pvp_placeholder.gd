extends Control

func _ready() -> void:
    var navigation := preload("res://core/back_navigation.gd").new()
    navigation.destination = "res://ui/menus/main_menu.tscn"
    add_child(navigation)
    var bg := ColorRect.new()
    bg.color = Color(0.012, 0.025, 0.045)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(520, 260)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.025, 0.065, 0.095, 0.98)
    style.border_color = Color(0.15, 0.78, 0.91)
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    panel.add_theme_stylebox_override("panel", style)
    center.add_child(panel)

    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 16)
    panel.add_child(column)

    var title := Label.new()
    title.text = "MODO BATALHA 1 V 1"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 27)
    title.add_theme_color_override("font_color", Color(0.72, 0.96, 1.0))
    column.add_child(title)

    var info := Label.new()
    info.text = "A próxima etapa será a seleção de criatura\\ne a conexão com o matchmaking online."
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.add_theme_font_size_override("font_size", 15)
    info.add_theme_color_override("font_color", Color(0.78, 0.86, 0.90))
    column.add_child(info)

    var back := Button.new()
    back.text = "VOLTAR AO MENU"
    back.custom_minimum_size = Vector2(0, 48)
    back.pressed.connect(navigation.go_back)
    column.add_child(back)
