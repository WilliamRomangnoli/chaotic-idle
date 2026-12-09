extends Node2D

var hud: BattleHud
var aim_finger := -1
var aim_center := Vector2.ZERO
const CANCEL := Vector2(915, 145)
var aim_point := Vector2.ZERO
var finger := -1
var stick := Vector2.ZERO
var held: Dictionary = {}
var center := Vector2(108, 428)
const ACTIONS := ["move_left", "move_right", "move_up", "move_down"]
const BUTTONS := [
	[Vector2(608, 390), 25.0, "T", "gear"],
	[Vector2(680, 390), 28.0, "PASSIVA", "passive"],
	[Vector2(378, 365), 26.0, "Z", "mugic0"],
	[Vector2(440, 365), 26.0, "X", "mugic1"],
	[Vector2(502, 365), 26.0, "C", "mugic2"],
	[Vector2(875, 461), 54.0, "SOCO", "attack"],
	[Vector2(750, 470), 35.0, "1", "skill1"],
	[Vector2(755, 385), 35.0, "2", "skill2"],
	[Vector2(825, 310), 35.0, "3", "skill3"],
	[Vector2(675, 485), 29.0, "CORRER", "run"],
	[Vector2(915, 345), 32.0, "DASH", "jump"]
]

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			var nav := get_tree().current_scene.get_node_or_null("BattleNavigation")
			if is_instance_valid(nav) and nav.call("blocks_touch", event.position):
				return
			if finger == -1 and p.distance_to(center) <= 88.0:
				finger = event.index
				_move(p)
				get_viewport().set_input_as_handled()
				return
			for b in BUTTONS:
				if p.distance_to(b[0]) <= b[1]:
					var action: String = b[3]
					if action == "gear":
						hud.use_gear()
					elif action == "passive":
						hud.use_passive()
					elif action.begins_with("mugic"):
						hud.use_mugic(int(action.substr(5)))
					elif action.begins_with("skill") or action == "attack":
						var idx := 3 if action == "attack" else int(action.substr(5)) - 1
						if hud.is_homing(hud.aim_index):
							hud.cancel_aim()
						if aim_finger == -1 and hud.begin_aim(idx, true) and not hud.is_homing(idx):
							aim_finger = event.index
							aim_center = b[0]
							aim_point = p
					else:
						held[event.index] = action
						Input.action_press(action)
					queue_redraw()
					get_viewport().set_input_as_handled()
					return
			if hud.is_homing(hud.aim_index) and is_instance_valid(hud.aim_actor):
				if p.distance_to(CANCEL) < 42.0:
					hud.cancel_aim()
				else:
					var canvas_transform: Transform2D = hud.aim_actor.get_canvas_transform()
					var world_point: Vector2 = canvas_transform.affine_inverse() * event.position
					hud.select_homing(world_point)
				get_viewport().set_input_as_handled()
		else:
			if event.index == aim_finger:
				if event.canceled or p.distance_to(CANCEL) < 42.0:
					hud.cancel_aim()
				else:
					_aim_drag(p)
					hud.release_aim()
				aim_finger = -1
				get_viewport().set_input_as_handled()
			elif event.index == finger:
				finger = -1
				_move(center)
				get_viewport().set_input_as_handled()
			elif held.has(event.index):
				var action: String = held[event.index]
				held.erase(event.index)
				if not held.values().has(action):
					Input.action_release(action)
				queue_redraw()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == aim_finger:
		_aim_drag(get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		_move(get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()

func _aim_drag(p: Vector2) -> void:
	aim_point = p
	var d := p - aim_center
	hud.aim_distance = clampf(d.length()/100.0,0.0,1.0)*hud.ground_range(hud.aim_index)
	if d.length() > 1.0:
		hud.aim_direction = d.normalized()

func _move(p: Vector2) -> void:
	stick = (p - center).limit_length(56.0)
	var v := stick / 56.0
	var strengths := [maxf(-v.x, 0), maxf(v.x, 0), maxf(-v.y, 0), maxf(v.y, 0)]
	for i in 4:
		if strengths[i] > 0.18:
			Input.action_press(ACTIONS[i], strengths[i])
		else:
			Input.action_release(ACTIONS[i])
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset()

func _exit_tree() -> void:
	_reset()

func _reset() -> void:
	aim_finger = -1
	if is_instance_valid(hud):
		hud.cancel_aim()
	finger = -1
	stick = Vector2.ZERO
	for action in ACTIONS + ["attack", "run", "jump"]:
		if InputMap.has_action(action):
			Input.action_release(action)
	held.clear()
	queue_redraw()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if aim_finger >= 0 or (is_instance_valid(hud) and hud.is_homing(hud.aim_index)):
		draw_circle(CANCEL, 42.0, Color(0.6,0.1,0.1,0.8))
		draw_string(ThemeDB.fallback_font, CANCEL + Vector2(-40,5), "CANCELAR", HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color.WHITE)
		if aim_finger >= 0:
			draw_line(aim_center, aim_center + (aim_point-aim_center).limit_length(50.0), Color(0.3,1,0.65), 3.0)
	_ring(center, 83.0, false)
	draw_arc(center, 62, 0, TAU, 64, Color(0.7, 0.65, 0.48, 0.65), 2, true)
	_ring(center + stick, 25.0, finger != -1)
	for b in BUTTONS:
		var p: Vector2 = b[0]
		var r: float = b[1]
		var action: String = b[3]
		_ring(p, r, held.values().has(action))
		var label: String = b[2]
		var texture: Texture2D = null
		var tint: Color = Color.WHITE
		var font_size: int = 14
		if is_instance_valid(hud):
			if action == "gear":
				texture = BattleHud.GEAR.icon(hud.gear_id)
				label = hud.gear_label()
				if not hud.can_gear(): tint = Color(0.38,0.38,0.38)
			elif action == "passive":
				texture = BattleHud.PASSIVE_ICON
				label = hud.passive_label()
				if not hud.can_passive() and not hud.frafdo:
					tint = Color(0.38, 0.38, 0.38)
			elif action.begins_with("mugic"):
				var mi: int = int(action.substr(5))
				var equipped: bool = hud.mugic_equipped(mi)
				texture = hud.mugic_icon(mi)
				label = ""
				if equipped:
					if not hud.can_mugic(mi):
						tint = Color(0.38, 0.38, 0.38)
					if hud.mugic_spent[mi]:
						label = "USADO"
					elif hud.mugic_pending_slots[mi]:
						label = "..."
					elif hud.mugic_count - hud.mugic_pending < hud.mugic_cost(mi):
						label = "SEM MC"
			elif action == "attack" or action.begins_with("skill"):
				var idx: int = 3 if action == "attack" else int(action.substr(5)) - 1
				texture = hud.skill_icon(idx)
				label = ""
				if idx != 3 and hud._cd_left[idx] > 0.0:
					tint = Color(0.35, 0.35, 0.35)
					label = str(ceili(hud._cd_left[idx]))
					font_size = 22
					draw_arc(p, r + 4, -PI/2, -PI/2 + TAU * hud._cd_left[idx] / hud.skill_cooldowns[idx], 48, Color(0.2, 0.8, 1), 4, true)
			elif action == "jump":
				texture = BattleHud.DASH_ICON
				label = ""
				if is_instance_valid(hud.aim_actor):
					var dash_cd: float = hud.aim_actor.dash_cooldown
					if dash_cd > 0.0:
						tint = Color(0.38, 0.38, 0.38)
						label = str(ceili(dash_cd))
						font_size = 22
						draw_arc(p, r + 4, -PI/2, -PI/2 + TAU * dash_cd / 10.0, 48, Color(0.2, 0.8, 1), 4, true)
		if texture != null:
			var half: float = r * 0.76
			draw_texture_rect(texture, Rect2(p - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, tint)
		if not label.is_empty():
			var text_pos: Vector2 = p + Vector2(-r, 5)
			draw_string_outline(ThemeDB.fallback_font, text_pos, label, HORIZONTAL_ALIGNMENT_CENTER, r * 2, font_size, 5, Color.BLACK)
			draw_string(ThemeDB.fallback_font, text_pos, label, HORIZONTAL_ALIGNMENT_CENTER, r * 2, font_size, Color.WHITE)

func _ring(p: Vector2, r: float, active: bool) -> void:
	draw_circle(p, r, Color(0.06, 0.14, 0.2, 0.83 if active else 0.58), true, -1, true)
	draw_arc(p, r, 0, TAU, 64, Color(0.75, 0.63, 0.39, 0.9), 2, true)
	draw_arc(p, r+5, -PI*0.8, PI*0.5, 48, Color(0.25, 0.8, 0.95, 0.8), 3, true)
