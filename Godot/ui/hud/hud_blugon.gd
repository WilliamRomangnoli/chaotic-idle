class_name BlugonHud
extends CanvasLayer
## HUD do Blugon no estilo do conceito do Siado: moldura dourada, retrato, nome,
## elementos, Mugic, barra de energia (a vida) e os 4 atributos.
## No centro embaixo ficam os 3 ataques das teclas 1, 2 e 3, com recarga.
## Tudo é montado por código: BlugonHud.new() + add_child().

signal skill_used(index: int)

const SHEET_PATH := "res://creatures/blugon/blugon_sheet.png"
const WATER_BONUS := 5.0  # "Water 5": ataques de Água causam +5 de dano

const C_BG := Color(0.07, 0.06, 0.05, 0.95)
const C_GOLD := Color(0.88, 0.68, 0.22)
const C_GOLD_DARK := Color(0.45, 0.33, 0.10)
const C_CHIP := Color(0.13, 0.12, 0.11)
const C_SUB := Color(0.62, 0.68, 0.78)

# A carta do Blügon não mostra os valores. Use -1 para mostrar "—" e troque pelos números.
const STATS := [
	{"kind": "heart", "color": Color(0.95, 0.27, 0.32), "value": -1},   # Coragem
	{"kind": "bolt", "color": Color(0.98, 0.85, 0.22), "value": -1},    # Poder
	{"kind": "eye", "color": Color(0.27, 0.66, 0.96), "value": -1},     # Sabedoria
	{"kind": "arrows", "color": Color(0.42, 0.86, 0.28), "value": -1},  # Velocidade
]
const MUGIC := -1  # -1 mostra "—"
const ELEMENT_ACTIVE := 3  # 0 Fogo, 1 Ar, 2 Terra, 3 Água

var skill_cooldowns: Array[float] = [1.0, 3.0, 6.0]

const SLOT := 60.0

var _bar: EnergyBar
var _energy_text: EnergyText
var _slot_overlays: Array[ColorRect] = []
var _slot_timers: Array[Label] = []
var _cd_left: Array[float] = [0.0, 0.0, 0.0]


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_status_panel(root)
	_build_skill_bar(root)


func set_energy(current: float, maximum: float) -> void:
	_bar.set_values(current, maximum)
	_energy_text.set_values(current, maximum)


## Tenta usar o ataque (0, 1 ou 2). Retorna false se ainda estiver recarregando.
func use_skill(index: int) -> bool:
	if _cd_left[index] > 0.0:
		return false
	_cd_left[index] = skill_cooldowns[index]
	skill_used.emit(index)
	return true


## Dano final de um ataque, somando o bônus "Água 5" quando for de Água.
func water_damage(base: float) -> float:
	return base + WATER_BONUS


func _process(delta: float) -> void:
	for i in 3:
		if _cd_left[i] > 0.0:
			_cd_left[i] = maxf(0.0, _cd_left[i] - delta)
		var ratio := _cd_left[i] / skill_cooldowns[i]
		_slot_overlays[i].size.y = SLOT * ratio
		_slot_timers[i].text = "%.1f" % _cd_left[i] if _cd_left[i] > 0.0 else ""


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1: use_skill(0)
			KEY_2: use_skill(1)
			KEY_3: use_skill(2)


# ---------------------------------------------------------------- painel de status

func _build_status_panel(root: Control) -> void:
	var panel := Panel.new()
	panel.position = Vector2(12, 378)
	panel.size = Vector2(346, 150)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _box(C_BG, C_GOLD, 14, 3))
	root.add_child(panel)

	# retrato
	var frame := Panel.new()
	frame.position = Vector2(14, 24)
	frame.size = Vector2(76, 76)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _box(Color(0.60, 0.78, 0.94), C_GOLD, 8, 2))
	panel.add_child(frame)
	var sheet := load(SHEET_PATH) as Texture2D
	if sheet == null:
		push_error("Não achei %s. Coloque o arquivo na raiz do projeto (res://)." % SHEET_PATH)
	else:
		var portrait := Portrait.new()
		portrait.tex = sheet
		portrait.position = Vector2(4, 4)
		portrait.size = Vector2(68, 68)
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(portrait)

	# nome e tribo
	panel.add_child(_label("BLÜGON", 30, Color.WHITE, Vector2(100, 2), true))
	panel.add_child(_label("OverWorld Elementalist", 12, C_SUB, Vector2(100, 40), false))

	# elementos (só Água acesa)
	var elements := ElementRow.new()
	elements.active = ELEMENT_ACTIVE
	elements.position = Vector2(246, 14)
	elements.size = Vector2(84, 20)
	elements.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(elements)

	# mugic
	panel.add_child(_label("Mugic", 12, C_SUB, Vector2(246, 42), false))
	var hex := HexBadge.new()
	hex.text = "—" if MUGIC < 0 else str(MUGIC)
	hex.position = Vector2(300, 38)
	hex.size = Vector2(26, 26)
	hex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hex)

	# energia
	panel.add_child(_label("Energia", 13, C_SUB, Vector2(100, 62), false))
	_energy_text = EnergyText.new()
	_energy_text.position = Vector2(180, 56)
	_energy_text.size = Vector2(150, 28)
	_energy_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_energy_text)
	_bar = EnergyBar.new()
	_bar.position = Vector2(100, 84)
	_bar.size = Vector2(230, 16)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_bar)
	set_energy(100.0, 100.0)  # placeholder: a carta mostra Energy 0, defina o valor real

	# atributos
	for i in STATS.size():
		var st: Dictionary = STATS[i]
		var chip := Panel.new()
		chip.position = Vector2(12.0 + i * 82.0, 112)
		chip.size = Vector2(76, 30)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", _box(C_CHIP, C_GOLD_DARK, 8, 2))
		panel.add_child(chip)

		var icon := StatIcon.new()
		icon.kind = st["kind"]
		icon.color = st["color"]
		icon.position = Vector2(5, 3)
		icon.size = Vector2(22, 22)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(icon)

		var v: int = st["value"]
		var num := _label("—" if v < 0 else str(v), 18, Color.WHITE, Vector2(30, 1), true)
		chip.add_child(num)

		var line := ColorRect.new()
		line.color = st["color"]
		line.position = Vector2(30, 22)
		line.size = Vector2(36, 3)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(line)


# ---------------------------------------------------------------- barra de ataques

func _build_skill_bar(root: Control) -> void:
	var gap := 10.0
	var total := 3.0 * SLOT + 2.0 * gap
	var start_x := (960.0 - total) / 2.0
	for i in 3:
		var slot := Panel.new()
		slot.position = Vector2(start_x + i * (SLOT + gap), 540.0 - 12.0 - SLOT)
		slot.size = Vector2(SLOT, SLOT)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.clip_contents = true
		slot.add_theme_stylebox_override("panel", _box(C_BG, C_GOLD, 10, 3))
		root.add_child(slot)

		slot.add_child(_label(str(i + 1), 22, Color.WHITE, Vector2(SLOT / 2.0 - 7.0, SLOT / 2.0 - 16.0), true))

		var overlay := ColorRect.new()
		overlay.color = Color(0, 0, 0, 0.65)
		overlay.size = Vector2(SLOT, 0)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(overlay)
		_slot_overlays.append(overlay)

		var timer := _label("", 14, Color.WHITE, Vector2(0, SLOT / 2.0 - 10.0), false)
		timer.size = Vector2(SLOT, 20)
		timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(timer)
		_slot_timers.append(timer)


# ---------------------------------------------------------------- helpers

func _box(bg: Color, border: Color, radius: int, border_width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	return s


func _label(text: String, font_size: int, color: Color, pos: Vector2, bold: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if bold:  # negrito "falso": contorno da mesma cor
		l.add_theme_constant_override("outline_size", 1)
		l.add_theme_color_override("font_outline_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ================================================================ peças desenhadas

## Barra verde de energia com rastro vermelho quando perde vida.
class EnergyBar extends Control:
	var value := 1.0
	var max_value := 1.0
	var trail := 1.0

	func set_values(v: float, m: float) -> void:
		value = v
		max_value = maxf(m, 0.001)
		trail = maxf(trail, value) if value < trail else value
		queue_redraw()

	func _process(delta: float) -> void:
		if trail > value:
			trail = maxf(value, trail - max_value * 0.3 * delta)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.03, 0.04, 0.03))
		var tw := size.x * clampf(trail / max_value, 0.0, 1.0)
		var vw := size.x * clampf(value / max_value, 0.0, 1.0)
		draw_rect(Rect2(0, 0, tw, size.y), Color(0.85, 0.20, 0.15))
		draw_rect(Rect2(0, 0, vw, size.y), Color(0.30, 0.78, 0.22))
		draw_rect(Rect2(0, 0, vw, size.y * 0.45), Color(0.55, 0.95, 0.40, 0.45))
		for i in range(1, 8):
			var x := size.x * i / 8.0
			draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Color(0, 0, 0, 0.45), 1.0)
		draw_rect(r, Color(0.45, 0.33, 0.10), false, 2.0)


## Número grande da energia atual com o máximo menor ao lado (ex.: 28 /35).
class EnergyText extends Control:
	var cur := 0.0
	var maxi := 1.0

	func set_values(c: float, m: float) -> void:
		cur = c
		maxi = m
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var max_text := "/%d" % roundi(maxi)
		var cur_text := str(roundi(cur))
		var wmax := font.get_string_size(max_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var wcur := font.get_string_size(cur_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var base := size.y - 4.0
		draw_string(font, Vector2(size.x - wmax, base), max_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.62, 0.68, 0.78))
		var p := Vector2(size.x - wmax - wcur - 4.0, base)
		draw_string(font, p, cur_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		draw_string(font, p + Vector2(1, 0), cur_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)


## Ícones dos atributos: coração, raio, olho e setas.
class StatIcon extends Control:
	var kind := "heart"
	var color := Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		match kind:
			"heart":
				draw_circle(c + Vector2(-4.5, -3.0), 5.0, color)
				draw_circle(c + Vector2(4.5, -3.0), 5.0, color)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-9.0, -1.0), c + Vector2(9.0, -1.0), c + Vector2(0, 10.0)]), color)
			"bolt":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(3, -10), c + Vector2(-6, 2), c + Vector2(-1, 2),
					c + Vector2(-3, 10), c + Vector2(6, -3), c + Vector2(1, -3)]), color)
			"eye":
				var pts := PackedVector2Array()
				for i in 13:
					var t := i / 12.0
					pts.append(c + Vector2(lerpf(-10.0, 10.0, t), -sin(t * PI) * 6.0))
				for i in range(1, 12):
					var t := i / 12.0
					pts.append(c + Vector2(lerpf(10.0, -10.0, t), sin(t * PI) * 6.0))
				draw_colored_polygon(pts, color)
				draw_circle(c, 3.5, Color(0.05, 0.10, 0.20))
				draw_circle(c, 1.5, Color.WHITE)
			"arrows":
				for i in 3:
					var x := -9.0 + i * 6.0
					draw_polyline(PackedVector2Array([c + Vector2(x, -7), c + Vector2(x + 6, 0), c + Vector2(x, 7)]), color, 3.0)


## Quatro círculos (Fogo, Ar, Terra, Água); só o do Blugon fica aceso.
class ElementRow extends Control:
	const COLORS := [Color(0.95, 0.40, 0.25), Color(0.85, 0.90, 1.0), Color(0.72, 0.52, 0.30), Color(0.30, 0.70, 1.0)]
	var active := 3

	func _draw() -> void:
		for i in 4:
			var c := Vector2(10.0 + i * 21.0, 10.0)
			var col: Color = COLORS[i]
			var bg := Color(0.12, 0.12, 0.12)
			var ring := Color(0.30, 0.30, 0.30)
			var glyph := Color(0.38, 0.38, 0.38)
			if i == active:
				bg = col.darkened(0.55)
				ring = col.lightened(0.2)
				glyph = col
			draw_circle(c, 9.5, bg)
			draw_arc(c, 9.5, 0.0, TAU, 24, ring, 2.0)
			_glyph(i, c, glyph)

	func _glyph(i: int, c: Vector2, col: Color) -> void:
		match i:
			0:
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -7), c + Vector2(4, -1), c + Vector2(4.5, 3),
					c + Vector2(0, 7), c + Vector2(-4.5, 3), c + Vector2(-3.5, -1)]), col)
			1:
				draw_arc(c + Vector2(-1, -2), 3.0, -PI, PI * 0.5, 12, col, 1.5)
				draw_line(c + Vector2(-6, 3), c + Vector2(5, 3), col, 1.5)
			2:
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-7, 5), c + Vector2(-2, -5), c + Vector2(1, 0),
					c + Vector2(3.5, -3), c + Vector2(7, 5)]), col)
			3:
				draw_circle(c + Vector2(0, 2), 4.5, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-4.2, 0.5), c + Vector2(4.2, 0.5), c + Vector2(0, -7)]), col)


## Hexágono do Mugic com o número dentro.
class HexBadge extends Control:
	var text := "—"

	func _draw() -> void:
		var c := size / 2.0
		var pts := PackedVector2Array()
		for i in 6:
			var a := -PI / 2.0 + i * TAU / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * (size.x / 2.0 - 1.5))
		draw_colored_polygon(pts, Color(0.10, 0.08, 0.04))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.88, 0.68, 0.22), 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(0, c.y + 6.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color.WHITE)


## Retrato: recorta só o personagem do frame de frente e centraliza dentro da moldura.
class Portrait extends Control:
	var tex: Texture2D
	var src := Rect2(21, 16, 87, 124)  # área do Blugon no frame 0 do sheet (128x144)

	func _draw() -> void:
		if tex == null:
			return
		var k := minf(size.x / src.size.x, size.y / src.size.y)
		var d := src.size * k
		draw_texture_rect_region(tex, Rect2((size - d) / 2.0, d), src)
