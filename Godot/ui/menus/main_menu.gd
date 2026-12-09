extends Control

const PVP_SCENE := "res://ui/menus/pvp_selection.tscn"

var status_label: Label

func _ready() -> void:
    var navigation := preload("res://core/back_navigation.gd").new()
    navigation.destination = "res://ui/menus/login.tscn"
    add_child(navigation)
    _build_ui()

func _build_ui() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _add_background()

    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 12)
    root.add_theme_constant_override("margin_left", 70)
    root.add_theme_constant_override("margin_right", 70)
    root.add_theme_constant_override("margin_top", 24)
    root.add_theme_constant_override("margin_bottom", 22)
    add_child(root)

    var header := VBoxContainer.new()
    header.add_theme_constant_override("separation", 0)
    root.add_child(header)

    var logo := Label.new()
    logo.text = "◉  CHAOTIC"
    logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    logo.add_theme_font_size_override("font_size", 18)
    logo.add_theme_color_override("font_color", Color(1.0, 0.25, 0.20))
    header.add_child(logo)

    var title := Label.new()
    title.text = "CHAOTIC IDLE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 38)
    title.add_theme_color_override("font_color", Color(0.72, 0.96, 1.0))
    header.add_child(title)

    var version := Label.new()
    version.text = "VERSÃO DE TESTE INTERNO  v0.90"
    version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    version.add_theme_font_size_override("font_size", 11)
    version.add_theme_color_override("font_color", Color(0.62, 0.75, 0.82))
    header.add_child(version)

    var spacer := Control.new()
    spacer.custom_minimum_size.y = 5
    root.add_child(spacer)

    var player := Label.new()
    player.text = "JOGADOR: %s" % PlayerSession.player_name
    player.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player.add_theme_font_size_override("font_size", 13)
    player.add_theme_color_override("font_color", Color(0.35, 0.88, 0.98))
    root.add_child(player)

    var options := VBoxContainer.new()
    options.size_flags_vertical = Control.SIZE_EXPAND_FILL
    options.add_theme_constant_override("separation", 8)
    root.add_child(options)

    _add_option(options, "EXPLORAR O MUNDO", "VIAJE POR PERIM", "◈", Color(0.25, 0.85, 0.48), true, _open_exploration)
    _add_option(options, "MODO BATALHA 1 V 1", "LUTA RÁPIDA E CAÓTICA", "⚔", Color(0.95, 0.22, 0.10), true, _open_pvp)
    _add_option(options, "DECK BUILDER", "MONTE SEU DECK", "✦", Color(0.05, 0.72, 0.91), true, _open_deck)
    _add_option(options, "TREINAMENTO COM DECKS", "TESTE SUAS CARTAS CONTRA O DUMMY", "◇", Color(0.78, 0.20, 0.92), true, _open_solo)

    status_label = Label.new()
    status_label.text = "A/ENTER SELECIONAR | B/ESC VOLTAR | F6 LAB TIBIA"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_font_size_override("font_size", 12)
    status_label.add_theme_color_override("font_color", Color(0.65, 0.79, 0.85))
    root.add_child(status_label)

func _add_option(parent: VBoxContainer, title_text: String, subtitle_text: String, symbol: String, accent: Color, enabled: bool, callback: Callable) -> void:
    var button := Button.new()
    button.custom_minimum_size = Vector2(0, 78)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.disabled = not enabled
    button.add_theme_font_size_override("font_size", 22)
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_disabled_color", Color(0.75, 0.72, 0.80))
    button.add_theme_stylebox_override("normal", _option_style(Color(0.025, 0.065, 0.095, 0.96), accent, 2))
    button.add_theme_stylebox_override("hover", _option_style(Color(0.07, 0.12, 0.16, 0.99), accent.lightened(0.25), 4))
    button.add_theme_stylebox_override("pressed", _option_style(Color(0.09, 0.13, 0.17), accent, 2))
    button.add_theme_stylebox_override("disabled", _option_style(Color(0.035, 0.045, 0.075, 0.88), accent.darkened(0.2), 1))

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 20)
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(row)
    row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    row.offset_left = 18
    row.offset_right = -18

    var icon_label := Label.new()
    icon_label.text = symbol
    icon_label.custom_minimum_size = Vector2(75, 0)
    icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    icon_label.add_theme_font_size_override("font_size", 42)
    icon_label.add_theme_color_override("font_color", accent)
    icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(icon_label)

    var texts := VBoxContainer.new()
    texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    texts.alignment = BoxContainer.ALIGNMENT_CENTER
    texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(texts)

    var title := Label.new()
    title.text = title_text
    title.add_theme_font_size_override("font_size", 21)
    title.add_theme_color_override("font_color", Color.WHITE if enabled else Color(0.72, 0.75, 0.81))
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    texts.add_child(title)

    var subtitle := Label.new()
    subtitle.text = subtitle_text if enabled else subtitle_text + "  •  EM DESENVOLVIMENTO"
    subtitle.add_theme_font_size_override("font_size", 12)
    subtitle.add_theme_color_override("font_color", accent.lightened(0.25))
    subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    texts.add_child(subtitle)

    button.pressed.connect(callback)
    parent.add_child(button)

func _open_solo() -> void:
    get_tree().change_scene_to_file("res://ui/menus/deck_training_selection.tscn")

func _open_pvp() -> void:
    get_tree().change_scene_to_file(PVP_SCENE)

func _show_unavailable() -> void:
    status_label.text = "ESTA OPÇÃO AINDA ESTÁ EM DESENVOLVIMENTO."


func _add_background() -> void:
    var bg := ColorRect.new()
    bg.color = Color(0.012, 0.022, 0.04)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var glow := ColorRect.new()
    glow.color = Color(0.025, 0.15, 0.22, 0.38)
    glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(glow)

func _option_style(bg: Color, border: Color, border_size: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(border_size)
    style.set_corner_radius_all(12)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    return style

func _open_deck() -> void:
    get_tree().change_scene_to_file("res://ui/menus/deck_builder.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6:
        get_tree().change_scene_to_file("res://world/visual/tibia_lab.tscn")

func _open_exploration() -> void:
    get_tree().change_scene_to_file("res://modes/exploration/scenes/exploration.tscn")
