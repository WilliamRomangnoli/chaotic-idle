class_name BattleHud
extends CanvasLayer
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")
## HUD do Maxxor no estilo do conceito do CombatCreature: moldura dourada, retrato, nome,
## elementos, Mugic, barra de energia (a vida) e os 4 atributos.
## No centro embaixo ficam os 3 ataques das teclas 1, 2 e 3, com recarga.
## Tudo é montado por código: BattleHud.new() + add_child().

signal skill_used(index: int)
signal mugic_used(index: int)
signal passive_used
signal gear_used
const GEAR = preload("res://battlegears/battlegear_database.gd")
var gear_id := ""
var gear_state := "empty"
var gear_button: Button
func can_gear() -> bool:
	return combat_enabled and gear_state == "active" and GEAR.consumable(gear_id) and is_instance_valid(aim_actor) and aim_actor.energy > 0
func use_gear() -> void:
	if can_gear(): gear_used.emit()
func gear_label() -> String:
	return "USADO" if gear_state == "destroyed" else ("VAZIO" if gear_id.is_empty() else ("T" if GEAR.consumable(gear_id) else "AUTO"))
func update_gear(p: Dictionary) -> void:
	var id := str(p.get("battlegear", ""))
	if id != gear_id and is_instance_valid(gear_button): gear_button.icon = GEAR.icon(id)
	gear_id = id
	gear_state = str(p.get("gear_state", "active"))
	if is_instance_valid(gear_button):
		gear_button.disabled = not can_gear()
		gear_button.text = gear_label()

const PASSIVE_ICON = preload("res://ui/hud/skill_icons/passive.png")
const ABILITIES = preload("res://combat/rules/ability_database.gd")
var odu_bathax := false
var mudeenu := false
var passive_pending := false
var passive_button: Button
var passive_art: TextureRect
var passive_status: Label

func can_passive() -> bool:
	if mudeenu or odu_bathax: return false
	if chaor:
		return combat_enabled and not passive_pending and mugic_count >= 3 and is_instance_valid(aim_actor) and aim_actor.energy > 0
	return combat_enabled and not passive_pending and is_instance_valid(aim_actor) and ABILITIES.can_activate(frafdo, mugic_count - mugic_pending, aim_actor.energy)

func use_passive() -> void:
	if not can_passive():
		return
	if aim_online:
		passive_pending = true
		mugic_pending += 1
	passive_used.emit()
	_refresh_mugics()

func passive_label() -> String:
	if mudeenu or odu_bathax: return "AUTO"
	if chaor:
		return "..." if passive_pending else ("NEGAR" if mugic_count >= 3 else "SEM MC")
	if frafdo:
		return "AUTO"
	if passive_pending:
		return "..."
	if mugic_count - mugic_pending < 1:
		return "SEM MC"
	return ""

func _build_passive(root: Control) -> void:
	passive_button = Button.new()
	passive_button.position = Vector2(735, 410)
	passive_button.size = Vector2(44, 44)
	passive_button.flat = true
	passive_button.focus_mode = Control.FOCUS_NONE
	passive_button.tooltip_text = "Ganha 5 de energia por Mandiblor controlado (0 no 1x1)" if odu_bathax else "Support: Courage 5 por aliado OverWorld adjacente (0 no 1x1)" if frafdo else "Passiva: cura 10 de energia, custo 1 MC"
	passive_button.pressed.connect(use_passive)
	root.add_child(passive_button)
	passive_art = _control_art(passive_button, PASSIVE_ICON, "V")
	passive_status = _control_status(passive_button)
	passive_button.visible = not PlayerSession.is_touch_device()

const MUGICS = preload("res://mugics/mugic_manager.gd")
var mugic_count := 0
var deck_mugic_slots: Array = []

func mugic_card(index: int) -> Dictionary:
	var slots: Array = deck_mugic_slots if aim_online or not deck_mugic_slots.is_empty() else MUGICS.SLOTS
	if index < 0 or index >= slots.size(): return {}
	return MUGICS.DB.get_card(slots[index])

func mugic_cost(index: int) -> int:
	return int(mugic_card(index).get("cost", 0))

func mugic_equipped(index: int) -> bool:
	return index >= 0 and index < 3 and (aim_online or not deck_mugic_slots.is_empty() or not frafdo) and not mugic_card(index).is_empty()
var mugic_buttons: Array[Button] = []
var mugic_art: Array[TextureRect] = []
var mugic_status: Array[Label] = []
func mugic_icon(index: int) -> Texture2D:
	if not mugic_equipped(index): return EMPTY_MUGIC_ICON
	return load(str(mugic_card(index).icon)) as Texture2D
const EMPTY_MUGIC_ICON = preload("res://ui/hud/skill_icons/mugic_empty.png")
const DASH_ICON = preload("res://ui/hud/skill_icons/dash.png")
var mugic_pending := 0
var mugic_spent: Array = [false, false, false]
var mugic_pending_slots: Array = [false, false, false]

func set_mugic_count(value: int) -> void:
	mugic_count = value
	_refresh_mugics()

func can_mugic(index: int) -> bool:
	return index >= 0 and index < 3 and not mugic_spent[index] and not mugic_pending_slots[index] and combat_enabled and is_instance_valid(aim_actor) and mugic_equipped(index) and mugic_count - mugic_pending >= mugic_cost(index) and aim_actor.energy > 0.0

func consume_local_mugic(index: int) -> bool:
	if not can_mugic(index):
		return false
	mugic_spent[index] = true
	set_mugic_count(mugic_count - mugic_cost(index))
	return true

func use_mugic(index: int) -> void:
	if can_mugic(index):
		if aim_online:
			mugic_pending += mugic_cost(index)
			mugic_pending_slots[index] = true
		mugic_used.emit(index)
		_refresh_mugics()

func _refresh_mugics() -> void:
	if is_instance_valid(passive_button):
		passive_button.disabled = not can_passive()
		passive_art.modulate = Color.WHITE if can_passive() or frafdo or odu_bathax else Color(0.38, 0.38, 0.38)
		passive_status.text = passive_label()
	for i in mugic_buttons.size():
		mugic_buttons[i].disabled = not can_mugic(i)
		var equipped: bool = mugic_equipped(i)
		var card := mugic_card(i)
		mugic_buttons[i].tooltip_text = "%s — %s %d, custo %d MC" % [card.name, "cura" if card.effect == "heal" else "dano", int(card.amount), int(card.cost)] if equipped else "Slot vazio"
		mugic_art[i].texture = mugic_icon(i)
		mugic_art[i].modulate = Color.WHITE if can_mugic(i) or not equipped else Color(0.38, 0.38, 0.38)
		mugic_status[i].text = ""
		if equipped:
			if mugic_spent[i]:
				mugic_status[i].text = "USADO"
			elif mugic_pending_slots[i]:
				mugic_status[i].text = "..."
			elif mugic_count - mugic_pending < mugic_cost(i):
				mugic_status[i].text = "SEM MC"

func _control_art(parent: Control, texture: Texture2D, key: String) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.size = Vector2(44, 44)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	var tag := _label(key, 10, Color.WHITE, Vector2(2, 1), false)
	tag.add_theme_constant_override("outline_size", 4)
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tag)
	return art

func _control_status(parent: Control) -> Label:
	var status := _label("", 10, Color.WHITE, Vector2(0, 27), false)
	status.size = Vector2(44, 16)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_constant_override("outline_size", 4)
	status.add_theme_color_override("font_outline_color", Color.BLACK)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(status)
	return status

func _build_mugics(root: Control) -> void:
	for i in 3:
		var b := Button.new()
		b.position = Vector2(515 + i * 54, 410)
		b.size = Vector2(44, 44)
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Song of Resurgence — cura 20, custo 1 MC" if i == 0 and not frafdo else "Slot vazio"
		b.pressed.connect(use_mugic.bind(i))
		root.add_child(b)
		mugic_buttons.append(b)
		mugic_art.append(_control_art(b, EMPTY_MUGIC_ICON, ["Z", "X", "C"][i]))
		mugic_status.append(_control_status(b))
		b.visible = not PlayerSession.is_touch_device()
	_refresh_mugics()


const SHEET_PATH := "res://creatures/maxxor/maxxor_sheet.png"

const C_BG := Color(0.07, 0.12, 0.16, 0.92)
const C_GOLD := Color(0.88, 0.68, 0.22)
const C_GOLD_DARK := Color(0.45, 0.33, 0.10)
const C_CHIP := Color(0.13, 0.12, 0.11)
const C_SUB := Color(0.62, 0.68, 0.78)

# Valores ainda não definidos: use -1 para mostrar "—" e troque pelos números do Maxxor.
const STATS := [
	{"kind": "heart", "color": Color(0.95, 0.27, 0.32), "value": -1},   # Coragem
	{"kind": "bolt", "color": Color(0.98, 0.85, 0.22), "value": -1},    # Poder
	{"kind": "eye", "color": Color(0.27, 0.66, 0.96), "value": -1},     # Sabedoria
	{"kind": "arrows", "color": Color(0.42, 0.86, 0.28), "value": -1},  # Velocidade
]
const MUGIC := -1  # -1 mostra "—"
const ELEMENT_ACTIVE := 2  # 0 Fogo, 1 Ar, 2 Terra, 3 Água (Rock Wave = Terra)

# Índices: 0, 1, 2 = teclas 1, 2, 3 | 3 = soco básico (tecla Q)
var skill_cooldowns: Array[float] = [ATTACK_PARAMS.SLOT_COOLDOWNS[0], ATTACK_PARAMS.SLOT_COOLDOWNS[1], ATTACK_PARAMS.SLOT_COOLDOWNS[2], ATTACK_PARAMS.SLOT_COOLDOWNS[3]]

const SLOT := 60.0
const SKILL_ICONS = [preload("res://ui/hud/skill_icons/rock_wave.png"), preload("res://ui/hud/skill_icons/shadow_striker.png"), preload("res://ui/hud/skill_icons/lavalanche.png"), preload("res://ui/hud/skill_icons/soco_base.png")]
const SKILL_NAMES = ["Rock Wave", "Shadow Striker", "Lavalanche", "Soco básico"]
const FRAFDO_ICONS = [preload("res://ui/hud/skill_icons/ektoplasm.png"), preload("res://ui/hud/skill_icons/skeletal_strike.png"), preload("res://ui/hud/skill_icons/pulse.png"), preload("res://ui/hud/skill_icons/soco_base.png")]
const FRAFDO_NAMES = ["Ektoplasm", "Skeletal Strike", "Pulse", "Soco básico"]

const ATTACK_DB = preload("res://combat/rules/attack_database.gd")
var attack_hand: Array[int] = []
var skill_art: Array[TextureRect] = []

func set_attack_hand(cards: Array) -> void:
	if cards.size() != 3:
		return
	var next: Array[int] = []
	for card in cards:
		var id := int(card)
		if not ATTACK_DB.CARDS.has(id):
			return
		next.append(id)
	attack_hand = next
	for i in mini(3, skill_art.size()):
		skill_art[i].texture = skill_icon(i)
		var slot := skill_art[i].get_parent() as Control
		slot.tooltip_text = ATTACK_DB.card_name(attack_hand[i])

func skill_icon(index: int) -> Texture2D:
	if index >= 0 and index < attack_hand.size():
		var card: Dictionary = ATTACK_DB.CARDS[attack_hand[index]]
		var key: String = {"ektoplasm":"ektoplasm", "shadow_strike":"shadow_striker", "power_pulse":"pulse", "spirit_gust":"sprit_gust"}.get(card.key, card.key)
		var path := "res://ui/hud/skill_icons/" + key + ".png"
		if ResourceLoader.exists(path): return load(path) as Texture2D
		return null
	return FRAFDO_ICONS[index] if frafdo else SKILL_ICONS[index]


var frafdo := false
var chaor := false
var mobile_layout := false
var _bar: EnergyBar
var _energy_text: EnergyText
var _slot_overlays: Array[ColorRect] = []
var _slot_timers: Array[Label] = []
var _cd_left: Array[float] = [0.0, 0.0, 0.0, 0.0]


var dash_label: Label
var dash_art: TextureRect

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_status_panel(root)
	_build_skill_bar(root)
	mugic_count = MUGICS.initial_count("FRAFDO" if frafdo else "MAXXOR")
	_build_mugics(root)
	_build_passive(root)
	gear_button = Button.new()
	gear_button.position = Vector2(789,410)
	gear_button.size = Vector2(48,44)
	gear_button.expand_icon = true
	gear_button.focus_mode = Control.FOCUS_NONE
	gear_button.pressed.connect(use_gear)
	root.add_child(gear_button)
	gear_button.visible = not PlayerSession.is_touch_device()
	var dash_slot := Control.new()
	dash_slot.position = Vector2(681, 410)
	dash_slot.size = Vector2(44, 44)
	dash_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dash_slot)
	dash_art = _control_art(dash_slot, DASH_ICON, "SPACE")
	dash_label = _control_status(dash_slot)
	dash_slot.visible = not PlayerSession.is_touch_device()


## Compact only the visible desktop action controls, not the world or input layer.
func compact_desktop_actions() -> void:
	if PlayerSession.is_touch_device():
		return
	var root := get_child(0) as Control
	var origin := Vector2(515, 410)
	var destination := Vector2(515, 444)
	for i in range(1, root.get_child_count()):
		var control := root.get_child(i) as Control
		if control == null:
			continue
		control.position = destination + (control.position - origin) * 0.73
		control.scale = Vector2.ONE * 0.73


func set_energy(current: float, maximum: float) -> void:
	_bar.set_values(current, maximum)
	_energy_text.set_values(current, maximum)


## Tenta usar o ataque (0, 1 ou 2). Retorna false se ainda estiver recarregando.
var combat_enabled := true

func cooldown_for_card(index: int, card: int) -> float:
	var duration := ATTACK_PARAMS.cooldown_for_card(card) if index == 3 or card >= 0 else skill_cooldowns[index]
	skill_cooldowns[index] = duration
	return duration

func use_skill(index: int) -> bool:
	if not combat_enabled:
		return false
	if _cd_left[index] > 0.0:
		return false
	var card: int = attack_hand[index] if index < attack_hand.size() else -1
	_cd_left[index] = cooldown_for_card(index, card)
	skill_used.emit(index)
	return true


func _process(delta: float) -> void:
	_refresh_mugics()
	if is_instance_valid(dash_label) and is_instance_valid(aim_actor):
		var cd: float = aim_actor.dash_cooldown
		dash_label.text = str(ceili(cd)) + "s" if cd > 0.0 else ""
		dash_art.modulate = Color(0.38, 0.38, 0.38) if cd > 0.0 or not combat_enabled else Color.WHITE
	if not combat_enabled:
		cancel_aim()
	if aim_index >= 0 and not aim_touch and is_instance_valid(aim_actor):
		_update_mouse_aim()
	for i in 4:
		if _cd_left[i] > 0.0:
			_cd_left[i] = maxf(0.0, _cd_left[i] - delta)
		var ratio := clampf(_cd_left[i] / skill_cooldowns[i],0.0,1.0)
		_slot_overlays[i].size.y = SLOT if i != 3 and ratio > 0.0 else 0.0
		_slot_timers[i].text = str(ceili(_cd_left[i])) if i != 3 and _cd_left[i] > 0.0 else ""


const HOMING_RANGE: float = ATTACK_PARAMS.HOMING_RANGE
var aim_target: Node2D
var aim_actor: Node2D

func is_homing(index: int) -> bool:
	return index >= 0 and index < attack_hand.size() and ATTACK_PARAMS.is_homing(int(attack_hand[index]))

func homing_target_valid() -> bool:
	return is_instance_valid(aim_actor) and is_instance_valid(aim_target) and aim_target.visible and aim_actor.position.distance_to(aim_target.position) <= HOMING_RANGE

func select_homing(point: Vector2) -> void:
	if not combat_enabled or not is_homing(aim_index) or not homing_target_valid():
		return
	var local_point: Vector2 = aim_target.to_local(point)
	if not Rect2(-55.0, -145.0, 110.0, 175.0).has_point(local_point):
		return
	var direction: Vector2 = aim_target.global_position - aim_actor.global_position
	if direction.length_squared() > 0.0:
		aim_direction = direction.normalized()
	var index: int = aim_index
	cancel_aim()
	use_skill(index)

var training_mechanics: bool = false
var aim_online := false
var aim_index := -1
var aim_direction := Vector2.DOWN
var aim_distance := 0.0

func ground_range(index: int) -> float:
	if index < 0 or index >= attack_hand.size(): return 0.0
	return ATTACK_PARAMS.ground_range(attack_hand[index], training_mechanics)
var aim_touch := false
var aim_preview: Node2D

func configure_aim(actor: Node2D, online: bool = false) -> void:
	aim_actor = actor
	aim_online = online
	aim_preview = preload("res://combat/targeting/attack_aim_indicator.gd").new()
	actor.get_parent().add_child(aim_preview)
	aim_preview.hud = self

func begin_aim(index: int, touch: bool = false) -> bool:
	if not combat_enabled or aim_index >= 0 or _cd_left[index] > 0.0 or not is_instance_valid(aim_actor):
		return false
	aim_index = index
	aim_touch = touch
	aim_direction = aim_actor.facing.normalized()
	aim_distance = 0.0
	return true

func cancel_aim() -> void:
	aim_index = -1

func release_aim() -> void:
	var index := aim_index
	cancel_aim()
	if index >= 0:
		use_skill(index)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(aim_actor):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and not aim_touch:
		cancel_aim()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not aim_touch and is_homing(aim_index):
		select_homing(aim_actor.get_global_mouse_position())
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.echo:
		if event.physical_keycode == KEY_T:
			if event.pressed: use_gear()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_V:
			if event.pressed:
				use_passive()
			get_viewport().set_input_as_handled()
			return
		var mugic_index := [KEY_Z, KEY_X, KEY_C].find(event.physical_keycode)
		if mugic_index >= 0:
			if event.pressed:
				use_mugic(mugic_index)
			get_viewport().set_input_as_handled()
			return
		var index := [KEY_1, KEY_2, KEY_3, KEY_Q].find(event.physical_keycode)
		if index < 0:
			return
		if event.pressed:
			if is_homing(aim_index):
				cancel_aim()
			begin_aim(index)
		elif aim_index == index and not aim_touch and not is_homing(index):
			_update_mouse_aim()
			release_aim()
		get_viewport().set_input_as_handled()

func _update_mouse_aim() -> void:
	var d: Vector2 = aim_actor.get_parent().to_local(aim_actor.get_global_mouse_position()) - aim_actor.position
	aim_distance = minf(d.length(), ground_range(aim_index))
	if d.length() > 1.0:
		aim_direction = d.normalized()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_aim()

func _old_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1: use_skill(0)
			KEY_2: use_skill(1)
			KEY_3: use_skill(2)
			KEY_Q: use_skill(3)


# ---------------------------------------------------------------- painel de status

func _build_status_panel(root: Control) -> void:
	var panel := Panel.new()
	panel.position = Vector2(12, 42) if mobile_layout else Vector2(12, 378)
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
	var sheet := load("res://creatures/frafdo/frafdo_sheet.png" if frafdo else SHEET_PATH) as Texture2D
	if sheet == null:
		push_error("Não achei %s. Coloque o arquivo na raiz do projeto (res://)." % SHEET_PATH)
	else:
		var portrait := Portrait.new()
		portrait.tex = sheet
		if frafdo:
			portrait.src = Rect2(0, 512, 192, 128)
		portrait.position = Vector2(4, 4)
		portrait.size = Vector2(68, 68)
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(portrait)

	# nome e tribo
	panel.add_child(_label("FRAFDO" if frafdo else "MAXXOR", 30, Color.WHITE, Vector2(100, 2), true))
	panel.add_child(_label("OverWorld" if frafdo else "OverWorld Leader", 12, C_SUB, Vector2(100, 40), false))

	# elementos (só o do personagem aceso)
	var elements := ElementRow.new()
	elements.active = -1 if frafdo else ELEMENT_ACTIVE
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
	set_energy(100.0, 100.0)  # placeholder: defina a energia real do Maxxor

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
	var total := 4.0 * SLOT + 3.0 * gap
	var start_x := 515.0  # não encosta no painel de status
	for i in 4:
		var slot := Panel.new()
		var d := (i + 1) % 4  # o soco (Q) fica na primeira posição, antes de 1, 2 e 3
		slot.position = Vector2(start_x + d * (SLOT + gap), 540.0 - 12.0 - SLOT)
		slot.size = Vector2(SLOT, SLOT)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.clip_contents = true
		slot.add_theme_stylebox_override("panel", _box(C_BG, C_GOLD, 10, 3))
		root.add_child(slot)
		slot.visible = not mobile_layout

		var art := TextureRect.new()
		art.texture = skill_icon(i)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.position = Vector2(3, 3)
		art.size = Vector2(SLOT - 6, SLOT - 6)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(art)
		skill_art.append(art)
		slot.tooltip_text = FRAFDO_NAMES[i] if frafdo else SKILL_NAMES[i]
		var key := _label("Q" if i == 3 else str(i + 1), 16, Color.WHITE, Vector2(5, 3), false)
		key.add_theme_constant_override("outline_size", 5)
		key.add_theme_color_override("font_outline_color", Color.BLACK)
		slot.add_child(key)

		var overlay := ColorRect.new()
		overlay.color = Color(0, 0, 0, 0.65)
		overlay.size = Vector2(SLOT, 0)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(overlay)
		_slot_overlays.append(overlay)

		var timer := _label("", 28, Color.WHITE, Vector2(0, SLOT / 2.0 - 19.0), false)
		timer.add_theme_constant_override("outline_size", 6)
		timer.add_theme_color_override("font_outline_color", Color.BLACK)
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


## Quatro círculos (Fogo, Ar, Terra, Água); só o elemento do personagem fica aceso.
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
	var src := Rect2(45, 11, 101, 113)  # área do Maxxor no frame 0 do sheet (192x128)

	func _draw() -> void:
		if tex == null:
			return
		var k := minf(size.x / src.size.x, size.y / src.size.y)
		var d := src.size * k
		draw_texture_rect_region(tex, Rect2((size - d) / 2.0, d), src)
