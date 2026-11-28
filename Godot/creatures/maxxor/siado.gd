class_name Siado
extends CharacterBody2D

signal punch_hit(target: Node)
signal energy_changed(current: float, maximum: float)
## Maxxor (script ainda chamado Siado): andar com WASD (ou setas), correr com Shift e pular com Espaço.
## Visão de cima com pulo "falso": o corpo continua no chão e só o sprite sobe.

const SHEET_PATH := "res://creatures/maxxor/maxxor_sheet.png"
const COLS := 5
const ROWS := 8
const SPRITE_SCALE := 0.8
const FEET_Y := 60.0  # pixels do centro da célula (192x128) até os pés

# No sheet do Maxxor as LINHAS são as direções/poses e as COLUNAS são os frames.
# Linhas: 0 frente, 1 costas, 2 perfil direita, 3 3/4 frente, 4 perfil esquerda,
#         5 e 6 poses de ataque, 7 queda (5 frames).
# Ordem das direções: E, SE, S, SW, W, NW, N, NE.
# Se alguma direção ficar olhando pro lado errado, troque os números/flips aqui.
const DIR_ROW: Array[int] = [2, 3, 0, 3, 4, 4, 1, 2]
const DIR_FLIP: Array[bool] = [false, false, false, true, false, false, false, false]

# Colunas usadas em cada animação. "row" fixo (opcional) ignora a direção.
# "loop": false toca uma vez e segura o último frame.
const ANIMS := {
	"idle": {"cols": [0], "fps": 1.0},
	"walk": {"cols": [0, 1, 2, 3], "fps": 8.0},
	"run": {"cols": [0, 1, 2, 3], "fps": 12.0},
	# pulo: linha 6 do sheet (braços abertos no ar, agachado ao pousar)
	"jump": {"cols": [1], "fps": 1.0, "row": 6},
	"fall": {"cols": [1], "fps": 1.0, "row": 6},
	"land": {"cols": [2], "fps": 1.0, "row": 6},
	# habilidades e soco: linha 5 do sheet (guarda, soco para a frente, volta)
	"cast": {"cols": [1, 2], "fps": 9.0, "row": 5, "loop": false},
	"punch": {"cols": [1, 2, 2, 3], "fps": 14.0, "row": 5, "loop": false},
	# queda: linha 7 do sheet (cai e fica no chão)
	"dead": {"cols": [1, 2, 3, 4], "fps": 6.0, "row": 7, "loop": false},
}

# Vida (energia): a HUD mostra isso na barra verde
const KNOCKBACK := 420.0
const INVULN_TIME := 0.6   # tempo sem levar dano depois de ser atingido
const RESPAWN_TIME := 3.0

const CAST_TIME := 0.3

# Soco básico (tecla Q)
const PUNCH_TIME := 0.3
const PUNCH_HIT_AT := 0.1   # segundo da animação em que o soco acerta
const PUNCH_RANGE := 70.0
const WIND_SHEET := "res://combat/maxxor/punch_wind_sheet.png"  # 4 frames de 64x56 do vento do soco
const PUNCH_DAMAGE := 10.0  # placeholder (chama take_damage(PUNCH_DAMAGE) se o alvo tiver)

var walk_speed := 140.0
var run_speed := 260.0
var accel := 1400.0
var air_accel := 500.0
var gravity := 1400.0
var jump_speed := 520.0
var land_time := 0.12

var height := 0.0      # altura do pulo (0 = no chão)
var vz := 0.0          # velocidade vertical do pulo
var facing := Vector2.DOWN

var _sprite: Sprite2D
var _state := "idle"
var _anim_time := 0.0
var _land_timer := 0.0
var _cast_timer := 0.0
var _punch_timer := 0.0
var _punch_hit_done := true
var max_energy := 100.0
var energy := 100.0

var _dead := false
var _dead_timer := 0.0
var _invuln := 0.0
var _spawn_pos := Vector2.ZERO
var _face_left := false  # último lado horizontal, usado para espelhar as poses de ataque


func _ready() -> void:
	_ensure_actions()
	add_to_group("player")
	_spawn_pos = position
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	_sprite = Sprite2D.new()
	_sprite.texture = load(SHEET_PATH)
	if _sprite.texture == null:
		push_error("Não achei %s. Coloque o arquivo na raiz do projeto (res://)." % SHEET_PATH)
	_sprite.hframes = COLS
	_sprite.vframes = ROWS
	_sprite.scale = Vector2.ONE * SPRITE_SCALE
	_sprite.offset = Vector2(0.0, -FEET_Y)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_invuln = maxf(0.0, _invuln - delta)
	if _dead:
		_dead_timer -= delta
		if _dead_timer <= 0.0:
			_respawn()
		velocity = velocity.move_toward(Vector2.ZERO, accel * delta)
		move_and_slide()
		_update_animation(delta, false)
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var running := Input.is_action_pressed("run")
	var target_speed := run_speed if running else walk_speed
	if _punch_timer > 0.0:
		target_speed *= 0.3  # quase parado durante o soco
	var a := accel if height <= 0.0 else air_accel
	velocity = velocity.move_toward(input_dir * target_speed, a * delta)
	if input_dir != Vector2.ZERO:
		facing = input_dir
		if input_dir.x != 0.0:
			_face_left = input_dir.x < 0.0

	if Input.is_action_just_pressed("attack") and _punch_timer <= 0.0:
		punch()

	if Input.is_action_just_pressed("jump") and height <= 0.0:
		vz = jump_speed

	if height > 0.0 or vz > 0.0:
		vz -= gravity * delta
		height += vz * delta
		if height <= 0.0:
			height = 0.0
			vz = 0.0
			_land_timer = land_time

	_land_timer = maxf(0.0, _land_timer - delta)
	_cast_timer = maxf(0.0, _cast_timer - delta)
	if _punch_timer > 0.0:
		_punch_timer = maxf(0.0, _punch_timer - delta)
		if not _punch_hit_done and PUNCH_TIME - _punch_timer >= PUNCH_HIT_AT:
			_punch_hit_done = true
			_punch_hit()
	move_and_slide()
	_update_animation(delta, running)


func _update_animation(delta: float, running: bool) -> void:
	var state := "idle"
	var speed := velocity.length()
	if _dead:
		state = "dead"
	elif _punch_timer > 0.0:
		state = "punch"
	elif _cast_timer > 0.0:
		state = "cast"
	elif height > 0.0:
		state = "jump" if vz > 0.0 else "fall"
	elif _land_timer > 0.0:
		state = "land"
	elif speed > 10.0:
		state = "run" if (running and speed > walk_speed + 20.0) else "walk"

	if state != _state:
		_state = state
		_anim_time = 0.0
	_anim_time += delta

	var anim: Dictionary = ANIMS[state]
	var cols: Array = anim["cols"]
	var fps: float = anim["fps"]
	var idx := int(_anim_time * fps)
	var col: int = cols[idx % cols.size()] if anim.get("loop", true) else cols[mini(idx, cols.size() - 1)]
	var dir_idx := _direction_index()
	var fixed_pose: bool = anim.has("row")
	var row: int = anim["row"] if fixed_pose else DIR_ROW[dir_idx]
	_sprite.frame = row * COLS + col
	if state == "cast" or state == "punch" or state == "dead":
		_sprite.flip_h = _face_left  # a pose de soco aponta para a direita
	else:
		_sprite.flip_h = false if fixed_pose else DIR_FLIP[dir_idx]
	_sprite.position.y = -height
	# pisca enquanto está invulnerável depois de levar dano
	_sprite.modulate = Color(1.0, 0.55, 0.55, 0.5) if (_invuln > 0.0 and int(_invuln * 20.0) % 2 == 0) else Color.WHITE
	queue_redraw()


# 0=E, 1=SE, 2=S, 3=SW, 4=W, 5=NW, 6=N, 7=NE (y positivo = para baixo na tela)
func _direction_index() -> int:
	return posmod(roundi(facing.angle() / (PI / 4.0)), 8)


func _draw() -> void:
	# sombra no chão, encolhe conforme o pulo sobe
	var s := 1.0 - clampf(height / 300.0, 0.0, 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 36.0 * s, Color(0, 0, 0, 0.35))


## Dano recebido (ex.: encostar no dummy). Empurra o personagem para longe de "from".
func take_damage(amount: float, from: Vector2 = Vector2.ZERO) -> void:
	if _dead or _invuln > 0.0:
		return
	energy = maxf(0.0, energy - amount)
	energy_changed.emit(energy, max_energy)
	_invuln = INVULN_TIME
	if from != Vector2.ZERO:
		velocity = (global_position - from).normalized() * KNOCKBACK
	if energy <= 0.0:
		_die()


func _die() -> void:
	_dead = true
	_dead_timer = RESPAWN_TIME
	height = 0.0
	vz = 0.0
	_punch_timer = 0.0
	_cast_timer = 0.0


func _respawn() -> void:
	_dead = false
	energy = max_energy
	energy_changed.emit(energy, max_energy)
	position = _spawn_pos
	velocity = Vector2.ZERO
	_invuln = 1.0


## Soco básico: acerta quem estiver no grupo "enemies" à frente, dentro do alcance.
func punch() -> void:
	_punch_timer = PUNCH_TIME
	_punch_hit_done = false


func _punch_hit() -> void:
	_spawn_wind()
	var dir := facing.normalized() if facing != Vector2.ZERO else Vector2.DOWN
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e is Node2D:
			continue
		var to: Vector2 = (e as Node2D).global_position - global_position
		if to.length() < PUNCH_RANGE and to.normalized().dot(dir) > 0.3:
			punch_hit.emit(e)
			if e.has_method("take_damage"):
				e.call("take_damage", PUNCH_DAMAGE)


## Vento que sai da mão no soco: arco branco com riscos de velocidade, some em 4 frames.
func _spawn_wind() -> void:
	var fx := SheetBurst.new()
	fx.texture = load(WIND_SHEET)
	fx.cols = 4
	fx.rows = 1
	fx.frames = [0, 1, 2, 3]
	fx.fps = 16.0
	fx.scale = Vector2.ONE * 1.4
	fx.flip_h = _face_left  # o arco do sheet aponta para a direita
	var side := -1.0 if _face_left else 1.0
	fx.position = position + Vector2(side * 44.0, -38.0 - height)  # altura da mão
	get_parent().add_child(fx)


## Toca a pose de ataque (usada ao lançar uma habilidade).
func cast() -> void:
	_cast_timer = CAST_TIME


func get_state() -> String:
	return _state


static func _ensure_actions() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"run": [KEY_SHIFT],
		"attack": [KEY_Q],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
