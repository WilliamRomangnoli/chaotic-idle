extends Node2D

var hud: MaxxorHud
var finger := -1
var stick := Vector2.ZERO
var held: Dictionary = {}
var center := Vector2(115, 435)
const ACTIONS := ["move_left", "move_right", "move_up", "move_down"]
const BUTTONS := [
	[Vector2(875, 445), 49.0, "SOCO", "attack"],
	[Vector2(775, 475), 35.0, "1", "skill1"],
	[Vector2(775, 380), 35.0, "2", "skill2"],
	[Vector2(875, 340), 35.0, "3", "skill3"],
	[Vector2(665, 475), 33.0, "CORRER", "run"],
	[Vector2(665, 390), 33.0, "PULO", "jump"]
]

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			if finger == -1 and p.distance_to(center) <= 88.0:
				finger = event.index
				_move(p)
				get_viewport().set_input_as_handled()
				return
			for b in BUTTONS:
				if p.distance_to(b[0]) <= b[1]:
					var action: String = b[3]
					if action.begins_with("skill"):
						hud.use_skill(int(action.substr(5)) - 1)
					else:
						held[event.index] = action
						Input.action_press(action)
					queue_redraw()
					get_viewport().set_input_as_handled()
					return
		else:
			if event.index == finger:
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
	elif event is InputEventScreenDrag and event.index == finger:
		_move(get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()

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
	finger = -1
	stick = Vector2.ZERO
	for action in ACTIONS + ["attack", "run", "jump"]:
		if InputMap.has_action(action):
			Input.action_release(action)
	held.clear()
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	_ring(center, 83.0, false)
	draw_arc(center, 62, 0, TAU, 64, Color(0.7, 0.65, 0.48, 0.65), 2, true)
	_ring(center + stick, 25.0, finger != -1)
	for b in BUTTONS:
		var p: Vector2 = b[0]
		var r: float = b[1]
		var action: String = b[3]
		_ring(p, r, held.values().has(action))
		var label: String = b[2]
		if is_instance_valid(hud) and (action == "attack" or action.begins_with("skill")):
			var idx := 3 if action == "attack" else int(action.substr(5)) - 1
			var half := r * 0.68
			var tint := Color.WHITE if idx == 3 or hud._cd_left[idx] <= 0.0 else Color(0.35, 0.35, 0.35)
			draw_texture_rect(hud.skill_icon(idx), Rect2(p - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, tint)
			label = ""
		if action.begins_with("skill") and is_instance_valid(hud):
			var i := int(action.substr(5)) - 1
			var cd: float = hud._cd_left[i]
			if cd > 0:
				label = str(ceili(cd))
				draw_arc(p, r + 4, -PI/2, -PI/2 + TAU * cd / hud.skill_cooldowns[i], 48, Color(0.2, 0.8, 1), 4, true)
		draw_string(ThemeDB.fallback_font, p + Vector2(-r, 5), label, HORIZONTAL_ALIGNMENT_CENTER, r*2, 22 if action.begins_with("skill") else 14, Color.WHITE)

func _ring(p: Vector2, r: float, active: bool) -> void:
	draw_circle(p, r, Color(0.06, 0.14, 0.2, 0.83 if active else 0.58), true, -1, true)
	draw_arc(p, r, 0, TAU, 64, Color(0.75, 0.63, 0.39, 0.9), 2, true)
	draw_arc(p, r+5, -PI*0.8, PI*0.5, 48, Color(0.25, 0.8, 0.95, 0.8), 3, true)
