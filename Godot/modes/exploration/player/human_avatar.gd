extends Node2D
const ATLAS = preload("res://assets/avatars/player_explorer_walk.png")
var map_script = preload("res://world/locations/forest_of_life/map.gd")
var movement_locked := false
var avoid_abyss := false
var direction := 0
var walking := false
var running := false
var elapsed := 0.0
var jump_time := 0.0
const JUMP_DURATION := 0.55
const HEIGHT := 48.0
var touch_move := Vector2.ZERO
var touch_run := false
var space_was_pressed := false

func request_jump() -> void:
	if jump_time <= 0.0:
		jump_time = JUMP_DURATION

func _physics_process(delta: float) -> void:
	var space_pressed := Input.is_physical_key_pressed(KEY_SPACE)
	var space_edge := space_pressed and not space_was_pressed
	space_was_pressed = space_pressed
	if movement_locked:
		walking = false
		return
	var keyboard := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var mapped := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var input_dir := ((keyboard if keyboard != Vector2.ZERO else mapped) + touch_move).limit_length()
	running = Input.is_action_pressed("run") or Input.is_physical_key_pressed(KEY_SHIFT) or touch_run
	if Input.is_action_just_pressed("jump") or space_edge:
		request_jump()
	var before := position
	var next: Vector2 = map_script.step(position, input_dir * (260.0 if running else 140.0) * delta)
	if not avoid_abyss or not map_script.in_abyss(next):
		position = next
	walking = position.distance_to(before) > 0.01
	if input_dir.length() > 0.1:
		if absf(input_dir.x) > absf(input_dir.y):
			direction = 1 if input_dir.x < 0 else 2
		else:
			direction = 0 if input_dir.y > 0 else 3
	if walking:
		elapsed += delta
	jump_time = maxf(0.0, jump_time - delta)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.42))
	draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.34))
	var elevation := sin(PI * jump_time / JUMP_DURATION) * 27.0
	var pose := Transform2D(0.0, Vector2(0, -elevation))
	if walking:
		var phase := int(floor(elapsed * (12.0 if running else 8.0))) % 4
		var side := direction == 1 or direction == 2
		var flip := direction == 2 or (direction == 3 and phase >= 2) or (direction == 0 and phase == 3)
		var column := phase
		if direction == 0 and phase == 3:
			column = 1
		elif direction == 3:
			column = phase % 2
		var row := 2 if direction == 3 else (1 if side else 0)
		var scale_factor := HEIGHT / 116.0
		draw_set_transform_matrix(pose * Transform2D.IDENTITY.scaled(Vector2(-1 if flip else 1, 1)))
		draw_texture_rect_region(ATLAS, Rect2(-64 * scale_factor, -122 * scale_factor, 128 * scale_factor, 128 * scale_factor), Rect2(column * 128, 627 + row * 128, 128, 128))
	else:
		var frame := Rect2(49.5, 15.5, 68, 134.5)
		if direction == 3:
			frame = Rect2(47, 474.5, 70, 137)
		elif direction == 1 or direction == 2:
			frame = Rect2(49.5, 320.5, 66, 144)
		var width := HEIGHT * frame.size.x / frame.size.y
		draw_set_transform(Vector2(0, -elevation), 0.0, Vector2(-1 if direction == 1 else 1, 1))
		draw_texture_rect_region(ATLAS, Rect2(-width / 2, -HEIGHT, width, HEIGHT), frame)
	draw_set_transform(Vector2.ZERO)
