extends CanvasLayer

var panel: PanelContainer
var portrait: TextureRect
var gear_icon: TextureRect
var gear_label: Label
const GEAR = preload("res://battlegears/battlegear_database.gd")
var heading: Label
var tribe: Label
var elements: HBoxContainer
var mugic: HBoxContainer
var energy_label: Label
var energy_bar: ProgressBar
var stats: Dictionary = {}
var meters: Dictionary = {}
var status_label: Label
var mugic_number: Label
var opponent := false
var dummy_mode := false
var displayed_id := ""
var touch_layout := false

func _ready() -> void:
 layer = 10
 panel = PanelContainer.new()
 add_child(panel)
 panel.position = Vector2(12, 12)
 panel.scale = Vector2(0.60, 0.60)
 panel.custom_minimum_size = Vector2(340, 0)
 panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
 panel.add_theme_stylebox_override("panel", style(Color("e6152029"), Color("d6b34e"), 12))
 var body = VBoxContainer.new()
 panel.add_child(body)
 var top = HBoxContainer.new()
 body.add_child(top)
 portrait = TextureRect.new()
 portrait.custom_minimum_size = Vector2(64, 64)
 portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 var frame = PanelContainer.new()
 frame.add_theme_stylebox_override("panel", style(Color("354958"), Color("c5a35d"), 8))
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
 var gear_column = VBoxContainer.new()
 top.add_child(gear_column)
 var gear_frame = PanelContainer.new()
 gear_frame.add_theme_stylebox_override("panel", style(Color("26333d"), Color("c5a35d"), 5))
 gear_column.add_child(gear_frame)
 gear_icon = TextureRect.new()
 gear_icon.custom_minimum_size = Vector2(64, 64)
 gear_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 gear_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 gear_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 gear_frame.add_child(gear_icon)
 gear_label = make_label(gear_column, "Vazio", 12)
 gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 var row = HBoxContainer.new()
 body.add_child(row)
 var keys = ["courage", "power", "wisdom", "speed"]
 var names = ["Coragem", "Poder", "Sabedoria", "Velocidade"]
 var icons = ["heart", "power", "eye", "speed"]
 var colors = [Color("ef5268"), Color("f7d247"), Color("56b8f1"), Color("83d849")]
 for i in range(4):
  var tile = PanelContainer.new()
  tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  tile.add_theme_stylebox_override("panel", style(Color("26333d"), Color("a88b3d"), 5))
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
 status_label = make_label(body, "Estados: —", 13)
 status_label.custom_minimum_size.x = 300
 status_label.clip_text = true
 ignore_mouse(panel)

func configure_layout(enemy: bool, touch: bool, dummy: bool = false) -> void:
 opponent = enemy
 dummy_mode = dummy
 touch_layout = touch
 panel.scale = Vector2.ONE * ((0.72 if enemy else 0.70) if touch else (0.52 if enemy else 0.60))
 if enemy:
  panel.add_theme_stylebox_override("panel", style(Color("e61e2029"), Color("a96559"), 8))
  energy_bar.add_theme_stylebox_override("fill", style(Color("b94e48"), Color("b94e48"), 4))
 _position_panel()

func _process(_delta: float) -> void:
 _position_panel()

func _position_panel() -> void:
 if not is_instance_valid(panel): return
 var extent := panel.size * panel.scale
 if opponent:
  panel.position = Vector2((960.0 - extent.x) * 0.5, 8)
 else:
  panel.position = Vector2((960.0 - extent.x) * 0.5 if touch_layout else 250.0, 532.0 - extent.y)

func set_creature(id: String, texture: Texture2D = null) -> void:
 if not is_node_ready():
  await ready
 displayed_id = id.to_upper()
 var data = preload("res://creatures/shared/creature_stats.gd").get_creature(id)
 heading.text = "DUMMY" if dummy_mode else str(data.get("name", id.to_upper()))
 set_battlegear(GEAR.equipped(id))
 tribe.text = "Treinamento" if dummy_mode else str(data.get("tribe", ""))
 portrait.texture = get_portrait("dummy" if dummy_mode else id)
 if portrait.texture == null and not dummy_mode:
  portrait.texture = texture
 for container in [elements, mugic]:
  for child in container.get_children():
   container.remove_child(child)
   child.queue_free()
 var active: Array = data.get("elements", [])
 for element in ["fire", "air", "earth", "water"]:
  var symbol = add_symbol(elements, element)
  if not active.has(element):
   symbol.modulate = Color(0.38, 0.38, 0.38, 0.65)
 add_symbol(mugic, "mugic")
 mugic_number = make_label(mugic, str(data.get("mugic", 0)), 16)
 ignore_mouse(panel)
 for key in stats:
  stats[key].text = str(data.get(key, "--"))
  stats[key].add_theme_color_override("font_color", Color("fff4d1"))
  meters[key].max_value = 120
  meters[key].value = float(data.get(key, 0))
 # Energy is supplied by the actual combat state, not the card.
 energy_label.text = "Energia: --"
 energy_bar.value = 0

func set_battlegear(id: String, state: String = "active") -> void:
 if gear_icon == null:
  return
 gear_icon.texture = GEAR.icon(id)
 gear_icon.modulate = Color(0.35,0.35,0.35) if state == "destroyed" else Color.WHITE
 gear_label.text = "Usado" if state == "destroyed" else ("Vazio" if id.is_empty() else id.replace("_", " ").capitalize())

func update_effective(p: Dictionary) -> void:
 var id := str(p.get("creature", "")).to_upper()
 if not id.is_empty() and id != displayed_id:
  set_creature(id)
 var labels: PackedStringArray = []
 for effect in p.get("status_effects", []):
  if effect is Dictionary:
   labels.append("%s %ds" % [("HIVE ATIVO" if effect.get("kind") == "hive_active" else str(effect.get("kind", "")).replace("_", " ")), ceili(float(effect.get("remaining", 0)))])
 status_label.text = "Estados: " + ("—" if labels.is_empty() else ", ".join(labels))
 status_label.tooltip_text = status_label.text
 for key in stats:
  var value: float = GEAR.TCG.discipline(p,key)
  var base: float = float(p.get("disciplines", {}).get(key, GEAR.TCG.profile(p.creature)[key]))
  stats[key].text = str(int(value))
  var stat_color: Color = Color("ef5350") if value < base else (Color("83d849") if value > base else Color("fff4d1"))
  stats[key].add_theme_color_override("font_color", stat_color)
  meters[key].max_value = maxf(120,value)
  meters[key].value = value
 var active: Array = p.get("elements",GEAR.TCG.profile(p.creature).elements)
 for i in range(4):
  if i < elements.get_child_count():
   elements.get_child(i).modulate = Color.WHITE if ["fire","air","earth","water"][i] in active else Color(0.38,0.38,0.38,0.65)

func update_mugic(count: int) -> void:
 if mugic == null:
  return
 if is_instance_valid(mugic_number):
  mugic_number.text = str(count)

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
 return preload("res://creatures/shared/creature_database.gd").portrait(id)

func add_symbol(parent: Control, key: String) -> TextureRect:
 var icon = TextureRect.new()
 icon.texture = load("res://ui/hud/icons/" + key + ".svg")
 icon.custom_minimum_size = Vector2(20, 20)
 icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 parent.add_child(icon)
 return icon
