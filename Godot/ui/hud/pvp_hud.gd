extends CanvasLayer

var panel: PanelContainer
var portrait: TextureRect
var heading: Label
var tribe: Label
var elements: HBoxContainer
var mugic: HBoxContainer
var energy_label: Label
var energy_bar: ProgressBar
var stats: Dictionary = {}
var meters: Dictionary = {}

func _ready() -> void:
 layer = 10
 panel = PanelContainer.new()
 add_child(panel)
 panel.position = Vector2(12, 12)
 panel.scale = Vector2(0.60, 0.60)
 panel.custom_minimum_size = Vector2(340, 0)
 panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
 panel.add_theme_stylebox_override("panel", style(Color("17170f"), Color("d6b34e"), 12))
 var body = VBoxContainer.new()
 panel.add_child(body)
 var top = HBoxContainer.new()
 body.add_child(top)
 portrait = TextureRect.new()
 portrait.custom_minimum_size = Vector2(64, 64)
 portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 var frame = PanelContainer.new()
 frame.add_theme_stylebox_override("panel", style(Color("7898ae"), Color("c5a35d"), 8))
 frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
 top.add_child(frame)
 frame.add_child(portrait)
 portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 var info = VBoxContainer.new()
 info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 top.add_child(info)
 heading = make_label(info, "CRIATURA", 24)
 tribe = make_label(info, "", 13)
 var symbols = HBoxContainer.new()
 info.add_child(symbols)
 elements = HBoxContainer.new()
 symbols.add_child(elements)
 mugic = HBoxContainer.new()
 symbols.add_child(mugic)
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
 var icons = ["heart", "power", "eye", "speed"]
 var colors = [Color("ef5268"), Color("f7d247"), Color("56b8f1"), Color("83d849")]
 for i in range(4):
  var tile = PanelContainer.new()
  tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  tile.add_theme_stylebox_override("panel", style(Color("242318"), Color("a88b3d"), 5))
  row.add_child(tile)
  var col = VBoxContainer.new()
  tile.add_child(col)
  var line = HBoxContainer.new()
  col.add_child(line)
  var icon = TextureRect.new()
  icon.texture = load("res://ui/hud/icons/" + icons[i] + ".svg")
  icon.custom_minimum_size = Vector2(22, 22)
  icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  line.add_child(icon)
  var value = make_label(line, "--", 18)
  value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  stats[keys[i]] = value
  var meter = ProgressBar.new()
  meter.max_value = 120
  meter.show_percentage = false
  meter.custom_minimum_size = Vector2(0, 4)
  meter.add_theme_stylebox_override("background", style(Color("353329"), Color("353329"), 2))
  meter.add_theme_stylebox_override("fill", style(colors[i], colors[i], 2))
  col.add_child(meter)
  meters[keys[i]] = meter
  tile.tooltip_text = names[i]
 ignore_mouse(panel)

func set_creature(id: String, texture: Texture2D = null) -> void:
 if not is_node_ready():
  await ready
 var data = preload("res://ui/hud/creature_stats.gd").get_creature(id)
 heading.text = str(data.get("name", id.to_upper()))
 tribe.text = str(data.get("tribe", ""))
 portrait.texture = get_portrait(id) if id.to_lower() == "maxxor" else (texture if texture != null else get_portrait(id))
 for container in [elements, mugic]:
  for child in container.get_children():
   container.remove_child(child)
   child.queue_free()
 var active: Array = data.get("elements", [])
 for element in ["fire", "air", "earth", "water"]:
  var symbol = add_symbol(elements, element)
  if not active.has(element):
   symbol.modulate = Color(0.38, 0.38, 0.38, 0.65)
 if data.has("mugic"):
  for i in range(int(data["mugic"])):
   add_symbol(mugic, "mugic")
 else:
  make_label(mugic, "--", 12)
 ignore_mouse(panel)
 for key in stats:
  stats[key].text = str(data.get(key, "--"))
  meters[key].value = float(data.get(key, 0))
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

func get_portrait(id: String) -> Texture2D:
 var path = ""
 var region = Rect2(0, 0, 192, 128)
 match id.to_lower():
  "maxxor":
   path = "res://creatures/maxxor/maxxor_sheet.png"
   region = Rect2(64, 8, 64, 68)
  "frafdo":
   path = "res://creatures/frafdo/frafdo_sheet.png"
   region = Rect2(0, 512, 192, 128)
 if path.is_empty() or not ResourceLoader.exists(path):
  return null
 var atlas = AtlasTexture.new()
 atlas.atlas = load(path)
 atlas.region = region
 return atlas

func add_symbol(parent: Control, key: String) -> TextureRect:
 var icon = TextureRect.new()
 icon.texture = load("res://ui/hud/icons/" + key + ".svg")
 icon.custom_minimum_size = Vector2(20, 20)
 icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 parent.add_child(icon)
 return icon
