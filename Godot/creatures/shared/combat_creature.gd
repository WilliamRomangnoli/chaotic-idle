class_name CombatCreature
extends CharacterBody2D

signal punch_hit(target: Node)
signal energy_changed(current: float, maximum: float)
## Maxxor (script ainda chamado CombatCreature): andar com WASD (ou setas), correr com Shift e pular com Espaço.
## Visão de cima com pulo "falso": o corpo continua no chão e só o sprite sobe.

const SHEET_PATH := "res://creatures/maxxor/maxxor_sheet.png"
const DASH_SHEET := preload("res://creatures/maxxor/maxxor_dash_sheet.png")
const DASH_VISUAL_TIME := 0.36
const MUGIC_SHEET := preload("res://creatures/maxxor/maxxor_mugic_sheet.png")
const COLS := 5
const ROWS := 9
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
	"mugic": {"cols": [0, 1, 2, 3, 4, 1, 0], "fps": 9.0, "row": 8, "loop": false},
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
const WIND_SHEET := "res://assets/attacks/punch_wind_sheet.png"  # 4 frames de 64x56 do vento do soco
const PUNCH_DAMAGE := 10.0  # placeholder (chama take_damage(PUNCH_DAMAGE) se o alvo tiver)

var walk_speed := 140.0
var run_speed := 260.0
var accel := 1400.0
var air_accel := 500.0
var gravity := 1400.0
const DASH_DURATION := 0.18
const DASH_SPEED := 120.0 / DASH_DURATION
const DASH_COOLDOWN := 10.0
var _dash_visual_timer := 0.0
var _dash_visual_left := false
var dash_remaining := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector2.ZERO
var land_time := 0.12

var height := 0.0      # altura do pulo (0 = no chão)
var vz := 0.0          # velocidade vertical do pulo
var external_attack_input := false
var punch_direction := Vector2.DOWN
var facing := Vector2.DOWN

const TIBIA_POSE_SCALE := {"mugic": 1.24, "passive": 1.18}
const TIBIA_FEET := {"dash": 53.0, "dead": 54.5, "hurt": 54.0, "idle": 54.0, "mugic": 55.5, "passive": 52.0, "punch": 53.0, "run": 53.0, "walk": 53.5, "walk_down": 54.5, "walk_up": 54.0}

var _maxxor_frames: Dictionary = {}
var _maxxor_fx: Node2D
var _sprite: Sprite2D
var _state := "idle"
var _anim_time := 0.0
var _land_timer := 0.0
var _cast_timer := 0.0
var _maxxor_mugic_timer := 0.0
var _maxxor_passive_timer := 0.0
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
	if _is_maxxor_v2():
		_load_maxxor_frames()
		_show_maxxor_frame("idle", 0, false)
		_maxxor_fx = preload("res://creatures/maxxor/maxxor_vfx.gd").new()
		add_child(_maxxor_fx)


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

	dash_cooldown = maxf(0.0, dash_cooldown - delta)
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

	if not external_attack_input and Input.is_action_just_pressed("attack") and _punch_timer <= 0.0:
		punch()

	if Input.is_action_just_pressed("jump") and dash_cooldown <= 0.0:
		dash_direction = (input_dir if input_dir != Vector2.ZERO else facing).normalized()
		dash_remaining = DASH_DURATION
		dash_cooldown = DASH_COOLDOWN
		play_dash_visual(dash_direction)
	var dashing := dash_remaining > 0.0
	if dashing:
		var step := minf(delta, dash_remaining)
		velocity = dash_direction * DASH_SPEED * step / delta
		dash_remaining = maxf(0.0, dash_remaining - step)
		running = true

	_land_timer = maxf(0.0, _land_timer - delta)
	_cast_timer = maxf(0.0, _cast_timer - delta)
	if _punch_timer > 0.0:
		_punch_timer = maxf(0.0, _punch_timer - delta)
		if not _punch_hit_done and PUNCH_TIME - _punch_timer >= PUNCH_HIT_AT:
			_punch_hit_done = true
			_punch_hit()
	move_and_slide()
	_update_animation(delta, running)
	if dashing and dash_remaining <= 0.0:
		velocity = input_dir * target_speed


func play_dash_visual(direction: Vector2) -> void:
	_dash_visual_timer = DASH_VISUAL_TIME
	_dash_visual_left = direction.x < 0.0 if absf(direction.x) > 0.01 else _face_left

func _update_animation(delta: float, running: bool) -> void:
	if _is_maxxor_v2():
		_update_maxxor_v2(delta, running)
		return
	_dash_visual_timer = maxf(0.0, _dash_visual_timer - delta)
	if not _dead and _dash_visual_timer > 0.0:
		_show_dash(DASH_SHEET)
		return
	_maxxor_mugic_timer = maxf(0.0, _maxxor_mugic_timer - delta)
	var state := "idle"
	var speed := velocity.length()
	if _dead:
		state = "dead"
	elif _maxxor_mugic_timer > 0.0:
		state = "mugic"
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
	if state == "mugic":
		if _sprite.texture != MUGIC_SHEET:
			_sprite.frame = 0
			_sprite.texture = MUGIC_SHEET
			_sprite.vframes = 1
			_sprite.hframes = 10
		_sprite.offset.y = -92.0
		_sprite.frame = mini(int(_anim_time * 12.0), 9)
	else:
		if _sprite.texture != load(SHEET_PATH):
			_sprite.frame = 0
			_sprite.texture = load(SHEET_PATH)
			_sprite.hframes = COLS
			_sprite.vframes = ROWS
			_sprite.offset.y = -FEET_Y
		_sprite.frame = row * COLS + col
	if state == "cast" or state == "punch" or state == "dead" or state == "mugic":
		_sprite.flip_h = _face_left  # a pose de soco aponta para a direita
	else:
		_sprite.flip_h = false if fixed_pose else DIR_FLIP[dir_idx]
	_sprite.position.y = -height
	# pisca enquanto está invulnerável depois de levar dano
	_sprite.modulate = Color(1.0, 0.55, 0.55, 0.5) if (_invuln > 0.0 and int(_invuln * 20.0) % 2 == 0) else Color.WHITE
	queue_redraw()


# 0=E, 1=SE, 2=S, 3=SW, 4=W, 5=NW, 6=N, 7=NE (y positivo = para baixo na tela)
func _show_dash(sheet: Texture2D) -> void:
	_state = "dash"
	_sprite.frame = 0
	_sprite.texture = sheet
	_sprite.vframes = 1
	_sprite.hframes = 12
	_sprite.offset = Vector2(0.0, -60.0)
	_sprite.frame = clampi(int((1.0 - _dash_visual_timer / DASH_VISUAL_TIME) * 12.0), 0, 11)
	_sprite.flip_h = _dash_visual_left
	_sprite.position.y = -height
	queue_redraw()

func _direction_index() -> int:
	return posmod(roundi(facing.angle() / (PI / 4.0)), 8)


func _draw() -> void:
	# sombra no chão, encolhe conforme o pulo sobe
	var s := 1.0 - clampf(height / 300.0, 0.0, 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	# Soft contact shadow, drawn on the ground rather than on the sprite.
	for i in range(8):
		var radius := lerpf(34.0, 19.0, float(i) / 7.0) * s
		draw_circle(Vector2.ZERO, radius, Color(0.035, 0.025, 0.018, 0.065))
	if _is_maxxor_v2():
		draw_circle(Vector2.ZERO, 15.0 * s, Color(0.035, 0.025, 0.018, 0.16))
	draw_set_transform(Vector2.ZERO)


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
	dash_remaining = 0.0
	_dash_visual_timer = 0.0
	dash_cooldown = 0.0
	_dead_timer = RESPAWN_TIME
	height = 0.0
	vz = 0.0
	_punch_timer = 0.0
	_cast_timer = 0.0
	_maxxor_mugic_timer = 0.0


func _respawn() -> void:
	_dead = false
	energy = max_energy
	energy_changed.emit(energy, max_energy)
	position = _spawn_pos
	velocity = Vector2.ZERO
	_invuln = 1.0


## Soco básico: acerta quem estiver no grupo "enemies" à frente, dentro do alcance.
func punch() -> void:
	punch_direction = facing
	_punch_timer = PUNCH_TIME
	_punch_hit_done = false


func _punch_hit() -> void:
	_spawn_wind()
	var dir := punch_direction.normalized() if punch_direction != Vector2.ZERO else Vector2.DOWN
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
func play_mugic() -> void:
	# Subclasses with their own sheet keep their existing cast behavior.
	if not _is_maxxor_v2() and _sprite.texture.resource_path != SHEET_PATH and _sprite.texture != MUGIC_SHEET:
		_cast_timer = 0.65
		return
	_maxxor_mugic_timer = 3.0 if _is_maxxor_v2() else 0.85
	if _is_maxxor_v2() and is_instance_valid(_maxxor_fx):
		_maxxor_fx.call("begin_mugic")
	_state = "mugic"
	_anim_time = 0.0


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


# New visual-only frames. Existing movement, timers and hit rules are unchanged.
func _is_maxxor_v2() -> bool:
	return get_script().resource_path == "res://creatures/shared/combat_creature.gd"

func _load_maxxor_frames() -> void:
	var counts := {"idle":8, "walk":8, "walk_up":8, "walk_down":8, "run":8, "punch":8, "dash":6, "hurt":4, "dead":6, "passive":8, "mugic":36}
	for key in counts:
		var frames: Array[Texture2D] = []
		for i in range(int(counts[key])):
			frames.append(load("res://creatures/maxxor/animation_v2/%s/%02d.png" % [key, i]) as Texture2D)
		_maxxor_frames[key] = frames

func _show_maxxor_frame(key: String, index: int, left: bool) -> void:
	var frames: Array = _maxxor_frames[key]
	# Visual scale is reset on every pose transition; gameplay radius is untouched.
	_sprite.scale = Vector2.ONE * SPRITE_SCALE * float(TIBIA_POSE_SCALE.get(key, 1.0))
	_sprite.frame = 0
	_sprite.hframes = 1
	_sprite.vframes = 1
	_sprite.texture = frames[clampi(index, 0, frames.size()-1)]
	# Stable foot baseline per animation; no frame-to-frame jitter.
	_sprite.offset = Vector2(0, -54.0)
	_sprite.flip_h = left
	_sprite.position.y = -height

func play_passive() -> void:
	if _is_maxxor_v2():
		_maxxor_passive_timer = 0.8
		_state = "passive"
		_anim_time = 0.0

func _update_maxxor_v2(delta: float, running: bool) -> void:
	_dash_visual_timer = maxf(0.0, _dash_visual_timer - delta)
	_maxxor_mugic_timer = maxf(0.0, _maxxor_mugic_timer - delta)
	_maxxor_passive_timer = maxf(0.0, _maxxor_passive_timer - delta)
	var state := "idle"
	if _dead:
		state = "dead"
	elif _maxxor_mugic_timer > 0.0:
		state = "mugic"
	elif _dash_visual_timer > 0.0:
		state = "dash"
	elif _maxxor_passive_timer > 0.0:
		state = "passive"
	elif _punch_timer > 0.0:
		state = "punch"
	elif _cast_timer > 0.0:
		state = "cast"
	elif _invuln > 0.30:
		state = "hurt"
	elif velocity.length() > 10.0:
		if absf(velocity.y) > absf(velocity.x):
			state = "walk_up" if velocity.y < 0.0 else "walk_down"
		else:
			state = "run" if running else "walk"
	if state != _state:
		_state = state
		_anim_time = 0.0
	_anim_time += delta
	if state == "idle" and absf(facing.y) > absf(facing.x):
		_show_maxxor_frame("walk_up" if facing.y < 0.0 else "walk_down", 0, false)
	elif state == "mugic":
		_show_maxxor_frame("mugic", mini(int(_anim_time * 12.0), 35), _face_left)
	elif state == "passive":
		_show_maxxor_frame("passive", mini(int(_anim_time * 10.0), 7), _face_left)
	elif state == "cast":
		# New body poses; attack VFX remain in the existing combat effects.
		_show_maxxor_frame("punch", 1 + mini(int(_anim_time * 10.0), 2), _face_left)
	else:
		var fps: float = float({"idle":8.0,"walk":10.0,"walk_up":14.0 if running else 10.0,"walk_down":14.0 if running else 10.0,"run":14.0,"punch":26.0,"dash":17.0,"hurt":13.0,"dead":10.0}[state])
		var index := int(_anim_time * fps)
		var frames: Array = _maxxor_frames[state]
		if state in ["idle", "walk", "walk_up", "walk_down", "run"]:
			index %= frames.size()
		if state == "dash":
			index = int((1.0 - _dash_visual_timer / DASH_VISUAL_TIME) * 6.0)
		_show_maxxor_frame(state, index, false if state in ["walk_up", "walk_down"] else (_dash_visual_left if state == "dash" else _face_left))
	_sprite.position.y = -height
	if is_instance_valid(_maxxor_fx):
		_maxxor_fx.set("mugic_height", height)
		_maxxor_fx.call("update_effects", delta, state, velocity)
	_sprite.modulate = Color(1.0, 0.75, 0.75, 1.0) if (_invuln > 0.0 and int(_invuln * 20.0) % 2 == 0) else Color.WHITE
	queue_redraw()


# Visual only: independent particles, no changes to Mugic resolution.
func _spawn_mugic_particles() -> void:
	var fx := CPUParticles2D.new()
	fx.emitting = false
	fx.one_shot = true
	fx.amount = 16
	fx.lifetime = 0.55
	fx.explosiveness = 0.35
	fx.position = Vector2(-12.0 if _face_left else 12.0, -48.0)
	fx.direction = Vector2.UP
	fx.spread = 55.0
	fx.gravity = Vector2(0.0, -20.0)
	fx.initial_velocity_min = 18.0
	fx.initial_velocity_max = 45.0
	fx.scale_amount_min = 1.0
	fx.scale_amount_max = 2.0
	fx.color = Color(0.25, 0.8, 1.0, 0.85)
	fx.z_index = 2
	add_child(fx)
	fx.finished.connect(fx.queue_free)
	fx.emitting = true
