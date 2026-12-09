extends Node2D
var avatar
signal action_requested
var blocked := false
var finger := -1
var run_finger := -1
var stick := Vector2.ZERO
const CENTER := Vector2(108, 428)
const BUTTONS := [[Vector2(875,461),54.0,"PULAR"],[Vector2(750,470),35.0,"CORRER"],[Vector2(755,385),35.0,"VOAR"],[Vector2(825,310),35.0,"AÇÃO"]]

func _input(event: InputEvent) -> void:
	if blocked:
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			if finger == -1 and p.distance_to(CENTER) <= 88:
				finger = event.index
				_move(p)
			elif p.distance_to(BUTTONS[0][0]) <= BUTTONS[0][1]:
				avatar.request_jump()
			elif run_finger == -1 and p.distance_to(BUTTONS[1][0]) <= BUTTONS[1][1]:
				run_finger = event.index
				avatar.touch_run = true
			elif p.distance_to(BUTTONS[3][0]) <= BUTTONS[3][1]:
				action_requested.emit()
			elif p.distance_to(BUTTONS[2][0]) <= BUTTONS[2][1]:
				pass
			else:
				return
		elif event.index == finger:
			finger = -1
			_move(CENTER)
		elif event.index == run_finger:
			run_finger = -1
			avatar.touch_run = false
		else:
			return
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		_move(get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()

func _move(p: Vector2) -> void:
	stick = (p - CENTER).limit_length(56.0)
	avatar.touch_move = stick / 56.0 if stick.length() > 10.0 else Vector2.ZERO
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset()

func _exit_tree() -> void:
	_reset()

func _reset() -> void:
	finger = -1
	run_finger = -1
	stick = Vector2.ZERO
	if is_instance_valid(avatar):
		avatar.touch_move = Vector2.ZERO
		avatar.touch_run = false
	queue_redraw()

func _draw() -> void:
	_ring(CENTER, 83.0, false)
	draw_arc(CENTER, 62, 0, TAU, 64, Color(0.7, 0.65, 0.48, 0.65), 2, true)
	_ring(CENTER + stick, 25.0, finger != -1)
	for i in BUTTONS.size():
		var b: Array = BUTTONS[i]
		var p: Vector2 = b[0]
		var r: float = b[1]
		_ring(p, r, i == 1 and run_finger != -1)
		draw_string(ThemeDB.fallback_font, p + Vector2(-r,5), b[2], HORIZONTAL_ALIGNMENT_CENTER, r*2, 13, Color.WHITE if i != 2 else Color(0.55,0.6,0.65))

func _ring(p: Vector2, r: float, active: bool) -> void:
	draw_circle(p, r, Color(0.06, 0.14, 0.2, 0.83 if active else 0.58), true, -1, true)
	draw_arc(p, r, 0, TAU, 64, Color(0.75, 0.63, 0.39, 0.9), 2, true)
	draw_arc(p, r+5, -PI*0.8, PI*0.5, 48, Color(0.25, 0.8, 0.95, 0.8), 3, true)
