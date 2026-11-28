extends Control

const MENU_SCENE := "res://ui/menus/main_menu.tscn"

var name_input: LineEdit
var feedback_label: Label

func _ready() -> void:
    _build_ui()

func _build_ui() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _add_background()

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(500, 360)
    panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.055, 0.085, 0.96), Color(0.12, 0.78, 0.91), 3, 18))
    center.add_child(panel)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 18)
    content.add_theme_constant_override("margin_left", 34)
    content.add_theme_constant_override("margin_right", 34)
    content.add_theme_constant_override("margin_top", 28)
    content.add_theme_constant_override("margin_bottom", 28)
    panel.add_child(content)

    var logo := Label.new()
    logo.text = "CHAOTIC"
    logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    logo.add_theme_font_size_override("font_size", 22)
    logo.add_theme_color_override("font_color", Color(1.0, 0.24, 0.20))
    content.add_child(logo)

    var title := Label.new()
    title.text = "CHAOTIC IDLE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 42)
    title.add_theme_color_override("font_color", Color(0.72, 0.96, 1.0))
    content.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "VERSÃO DE TESTE INTERNO  •  DEV BUILD"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 12)
    subtitle.add_theme_color_override("font_color", Color(0.58, 0.72, 0.80))
    content.add_child(subtitle)

    var separator := HSeparator.new()
    content.add_child(separator)

    var prompt := Label.new()
    prompt.text = "IDENTIFICAÇÃO DO JOGADOR"
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.add_theme_font_size_override("font_size", 15)
    prompt.add_theme_color_override("font_color", Color(0.35, 0.88, 0.98))
    content.add_child(prompt)

    name_input = LineEdit.new()
    name_input.placeholder_text = "Digite seu nome..."
    name_input.max_length = 16
    name_input.virtual_keyboard_enabled = true
    name_input.custom_minimum_size = Vector2(0, 48)
    name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_input.add_theme_font_size_override("font_size", 19)
    name_input.add_theme_color_override("font_color", Color.WHITE)
    name_input.add_theme_color_override("font_placeholder_color", Color(0.48, 0.58, 0.65))
    name_input.add_theme_stylebox_override("normal", _panel_style(Color(0.035, 0.09, 0.13), Color(0.15, 0.58, 0.70), 2, 8))
    name_input.add_theme_stylebox_override("focus", _panel_style(Color(0.035, 0.09, 0.13), Color(0.25, 0.90, 1.0), 2, 8))
    name_input.text_submitted.connect(_on_enter_pressed)
    content.add_child(name_input)
    if PlayerSession.has_entered_name:
        name_input.text = PlayerSession.player_name

    feedback_label = Label.new()
    feedback_label.text = "Seu nome será exibido durante a sessão de teste."
    feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    feedback_label.add_theme_font_size_override("font_size", 12)
    feedback_label.add_theme_color_override("font_color", Color(0.65, 0.76, 0.82))
    content.add_child(feedback_label)

    var enter_button := Button.new()
    enter_button.text = "ENTRAR NO CHAOTIC IDLE"
    enter_button.custom_minimum_size = Vector2(0, 54)
    _style_button(enter_button, Color(0.02, 0.48, 0.61), Color(0.18, 0.88, 1.0))
    enter_button.pressed.connect(_enter_game)
    content.add_child(enter_button)

    var footer := Label.new()
    footer.text = "A/ENTER  •  CONFIRMAR"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_theme_font_size_override("font_size", 11)
    footer.add_theme_color_override("font_color", Color(0.48, 0.62, 0.70))
    content.add_child(footer)

    if not PlayerSession.is_touch_device():
        name_input.grab_focus()

func _on_enter_pressed(_text: String) -> void:
    _enter_game()

func _enter_game() -> void:
    var clean_name := name_input.text.strip_edges()
    if clean_name.length() < 2:
        feedback_label.text = "Digite pelo menos 2 caracteres."
        feedback_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.35))
        name_input.grab_focus()
        return

    PlayerSession.player_name = clean_name
    PlayerSession.has_entered_name = true
    get_tree().change_scene_to_file(MENU_SCENE)

func _add_background() -> void:
    var bg := ColorRect.new()
    bg.color = Color(0.012, 0.025, 0.045)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var glow := ColorRect.new()
    glow.color = Color(0.025, 0.18, 0.24, 0.34)
    glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(glow)
    var top_line := ColorRect.new()
    top_line.color = Color(0.10, 0.72, 0.85, 0.75)
    top_line.anchor_left = 0.0
    top_line.anchor_right = 1.0
    top_line.offset_bottom = 3
    add_child(top_line)

func _panel_style(bg: Color, border: Color, border_size: int, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(border_size)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    return style

func _style_button(button: Button, base: Color, accent: Color) -> void:
    button.add_theme_font_size_override("font_size", 18)
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_stylebox_override("normal", _panel_style(base, accent, 2, 9))
    button.add_theme_stylebox_override("hover", _panel_style(base.lightened(0.16), Color(0.75, 0.98, 1.0), 3, 9))
    button.add_theme_stylebox_override("pressed", _panel_style(base.darkened(0.2), accent, 2, 9))
