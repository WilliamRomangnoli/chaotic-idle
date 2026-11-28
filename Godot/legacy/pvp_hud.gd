extends CanvasLayer
class_name PvpHud

var panel: PanelContainer
var portrait: TextureRect
var heading: Label
var tribe: Label
var elements: Label
var mugic: Label
var energy_label: Label
var energy_bar: ProgressBar
var stats: Dictionary = {}

func _ready() -> void:
 layer = 10
 panel = PanelContainer.new()
 add_child(panel)
 panel.position = Vector2(16, 16)
 panel.custom_minimum_size = Vector2(320, 0)
 panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
 panel.add_theme_stylebox_override("panel", style(Color("17170f"), Color("d6b34e"), 12))
 var body = VBoxContainer.new()
 panel.add_child(body)
 var top = HBoxContainer.new()
 body.add_child(top)
 portrait = TextureRect.new()
 portrait.custom_minimum_size = Vector2(70, 84)
 portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 top.add_child(portrait)
 var info = VBoxContainer.new()
 info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 top.add_child(info)
 heading = make_label(info, "CRIATURA", 24)
 tribe = make_label(info, "", 13)
 elements = make_label(info, "", 12)
 mugic = make_label(info, "Mugic: --", 13)
 energy_label = make_label(info, "Energia: --", 16)
 energy_bar = ProgressBar.new()
 energy_bar.show_percentage = false
 energy_bar.custom_minimum_size.y = 12
 energy_bar.add_theme_stylebox_override("background", style(Color("303025"), Color("806b38"), 4))
 energy_bar.add_theme_stylebox_override("fill", style(Color("52b83c"), Color("52b83c"), 4))
 info.add_child(energy_bar)
 var row = HBoxContainer.new()
 body.add_child(row)
 var keys = ["courage", "power", "wisdom", "speed"]
 var names = ["Coragem", "Poder", "Sabedoria", "Velocidade"]
 var colors = [Color("ef5268"), Color("f7d247"), Color("56b8f1"), Color("83d849")]
 for i in range(4):
  var tile = PanelContainer.new()
  tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  tile.add_theme_stylebox_override("panel", style(Color("242318"), Color("a88b3d"), 5))
  row.add_child(tile)
  var col = VBoxContainer.new()
  tile.add_child(col)
  var value = make_label(col, "--", 20)
  value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  value.add_theme_color_override("font_color", colors[i])
  stats[keys[i]] = value
  var caption = make_label(col, names[i], 11)
  caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 ignore_mouse(panel)

func set_creature(id: String, texture: Texture2D = null) -> void:
 if not is_node_ready():
  await ready
 var data = CreatureStats.get_creature(id)
 heading.text = str(data.get("name", id.to_upper()))
 tribe.text = str(data.get("tribe", ""))
 portrait.texture = texture
 mugic.text = "Mugic: " + str(data.get("mugic", "--"))
 var active: Array = data.get("elements", [])
 elements.text = " / ".join(PackedStringArray(active)) if not active.is_empty() else ("Sem elementos" if not data.is_empty() else "Elementos: --")
 for key in stats:
  stats[key].text = str(data.get(key, "--"))
 # Energy is supplied by the actual combat state, not the card.
 energy_label.text = "Energia: --"
 energy_bar.value = 0

func update_energy(current: float, maximum: float) -> void:
 if not is_node_ready():
  await ready
 energy_bar.max_value = maxf(maximum, 1.0)
 energy_bar.value = clampf(current, 0.0, energy_bar.max_value)
 energy_label.text = "Energia: %d / %d" % [current, maximum]

func make_label(parent: Control, value: String, size: int) -> Label:
 var label = Label.new()
 label.text = value
 label.add_theme_font_size_override("font_size", size)
 label.add_theme_color_override("font_color", Color("fff4d1"))
 parent.add_child(label)
 return label

func style(bg: Color, edge: Color, radius: int) -> StyleBoxFlat:
 var s = StyleBoxFlat.new()
 s.bg_color = bg
 s.border_color = edge
 s.set_border_width_all(2)
 s.set_corner_radius_all(radius)
 s.content_margin_left = 6
 s.content_margin_right = 6
 s.content_margin_top = 3
 s.content_margin_bottom = 3
 return s

func ignore_mouse(node: Node) -> void:
 if node is Control:
  node.mouse_filter = Control.MOUSE_FILTER_IGNORE
 for child in node.get_children():
  ignore_mouse(child)
