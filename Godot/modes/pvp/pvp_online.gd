extends Node2D

const FLOATING_DAMAGE = preload("res://combat/shared/floating_damage.gd")
const ARENA := Rect2(48, 80, 864, 286)
const CONFIG = preload("res://network/pvp_config.gd")
var socket := WebSocketPeer.new()
var fighters: Array[Siado] = []
const NEW_HUD = preload("res://ui/hud/pvp_hud.gd")
const HEALTH_BAR = preload("res://ui/hud/creature_health_bar.gd")
var new_hud: CanvasLayer
var health_bars: Array[Node2D] = []
var status: Label
var hud: MaxxorHud
var you := -1
var joined := false
var combat_started := false
var countdown_label: Label
var fight_time := 0.0
var finished := false
var result_screen: CanvasLayer
var elapsed := 0.0
var send_timer := 0.0
var pending_attack := -1
var pending_jump := false
var targets: Array[Vector2] = []
var mobile_controls: Node2D
var navigation: CanvasLayer
var layer: CanvasLayer
var hit_tweens: Dictionary = {}
var hit_started: Dictionary = {}
const HIT_DURATION := 0.30

func _ready() -> void:
	Siado._ensure_actions()
	# Transformacao exclusivamente visual: coordenadas de rede intactas.
	var touch := PlayerSession.is_touch_device()
	var zoom := 0.50 if touch else 0.72
	scale = Vector2.ONE * zoom
	position = Vector2(480.0 * (1.0 - zoom), 170.0 if touch else 185.0)
	layer = CanvasLayer.new()
	add_child(layer)
	status = Label.new()
	status.position = Vector2(90, 12)
	status.size = Vector2(760, 55)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 20)
	layer.add_child(status)
	status.text = "Conectando ao servidor..."
	var nav = preload("res://core/back_navigation.gd").new()
	nav.destination = "res://ui/menus/pvp_selection.tscn"
	add_child(nav)
	navigation = nav
	if socket.connect_to_url(CONFIG.URL) != OK:
		status.text = "Falha ao conectar. Verifique pvp_config.gd."
		finished = true

func _process(delta: float) -> void:
	elapsed += delta
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not joined:
			joined = true
			_send({"type":"join", "name":PlayerSession.player_name, "creature":PlayerSession.selected_creature})
		while socket.get_available_packet_count() > 0:
			var msg = JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if msg is Dictionary:
				_message(msg)
	elif state == WebSocketPeer.STATE_CLOSED or (not joined and elapsed > 120.0):
		if is_instance_valid(result_screen):
			result_screen.call("unavailable")
		status.text = "Conexão encerrada. Volte e tente novamente."
		finished = true
		return
	if you < 0 or finished:
		return
	if not combat_started:
		pending_attack = -1
		pending_jump = false
		return
	if fight_time > 0.0:
		fight_time -= delta
		if fight_time <= 0.0:
			countdown_label.hide()
	if Input.is_action_just_pressed("jump"):
		pending_jump = true
	if Input.is_action_just_pressed("attack"):
		pending_attack = 3
	send_timer += delta
	if send_timer >= 0.05:
		send_timer = 0.0
		var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		_send({"type":"input", "x":v.x, "y":v.y, "run":Input.is_action_pressed("run"), "jump":pending_jump, "attack":pending_attack})
		pending_attack = -1
		pending_jump = false
	for i in fighters.size():
		var f: Siado = fighters[i]
		f.position = f.position.lerp(targets[i], minf(1.0, delta*20.0))
		f._cast_timer = maxf(0, f._cast_timer-delta)
		f._punch_timer = maxf(0, f._punch_timer-delta)
		f._update_animation(delta, f.velocity.length()>150)
		_apply_hurt_pose(f)

func _send(msg: Dictionary) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(msg))

func _message(msg: Dictionary) -> void:
	match msg.get("type", ""):
		"waiting":
			status.text = "Buscando adversário... (ESC ou seta para cancelar)"
		"match":
			if finished:
				_reset_round()
			you = int(msg.you)
			for i in 2:
				var p: Dictionary = msg.players[i]
				var f: Siado
				if p.creature == "FRAFDO":
					f = preload("res://creatures/frafdo/frafdo.gd").new()
				else:
					f = Siado.new()
				f.position = Vector2(p.x,p.y)
				add_child(f)
				f.set_physics_process(false)
				fighters.append(f)
				targets.append(f.position)
				var bar = HEALTH_BAR.new()
				f.add_child(bar)
				bar.z_index = 20
				bar.offset = Vector2(0, -110)
				bar.configure(str(p.name), i == you)
				health_bars.append(bar)
			hud = MaxxorHud.new()
			hud.combat_enabled = false
			hud.frafdo = msg.players[you].creature == "FRAFDO"
			add_child(hud)
			hud.skill_used.connect(_skill)
			# O placar superior substitui o painel de energia original.
			hud.get_child(0).get_child(0).hide()
			if PlayerSession.is_touch_device():
				for child in hud.get_child(0).get_children():
					child.hide()
				var overlay := CanvasLayer.new()
				overlay.layer = 11
				add_child(overlay)
				var controls = preload("res://ui/controls/mobile_controls.gd").new()
				controls.hud = hud
				overlay.add_child(controls)
				mobile_controls = controls
			new_hud = NEW_HUD.new()
			add_child(new_hud)
			new_hud.set_creature(str(msg.players[you].creature))
			status.position = Vector2(400, 12)
			status.size = Vector2(420, 55)
			_update_players(msg.players)
			_setup_countdown()
			_show_countdown(int(msg.get("countdown", 0)))
		"state":
			if you >= 0 and not finished:
				_update_players(msg.players)
				_show_countdown(int(msg.get("countdown", 0)))
				status.text = "PVP 1V1  |  %ds" % int(msg.remaining)
		"attack":
			if you >= 0 and not finished:
				_effect(msg)
		"result":
			if finished:
				return
			finished = true
			pending_attack = -1
			pending_jump = false
			if is_instance_valid(countdown_label):
				countdown_label.hide()
			if is_instance_valid(hud):
				hud.combat_enabled = false
			if is_instance_valid(mobile_controls):
				mobile_controls.call("_reset")
				mobile_controls.set_process_input(false)
				mobile_controls.hide()
			if is_instance_valid(navigation):
				navigation.set_process_input(false)
				navigation.hide()
			for f in fighters:
				f.velocity = Vector2.ZERO
				f._update_animation(0.0, false)
			var winner := int(msg.winner)
			status.text = "BATTLE COMPLETED"
			var result = preload("res://ui/menus/battle_result.gd").new()
			result.outcome = 0 if winner == -1 else (1 if winner == you else -1)
			result.reason = str(msg.get("reason", ""))
			add_child(result)
			result_screen = result
			result.rematch_requested.connect(func(): _send({"type":"rematch"}))
			result.exit_requested.connect(func(): _send({"type":"leave_result"}))
		"rematch_requested":
			if is_instance_valid(result_screen):
				result_screen.call("opponent_requested")
		"rematch_unavailable":
			if is_instance_valid(result_screen):
				result_screen.call("unavailable")

func _reset_round() -> void:
	for child in get_children():
		if child != layer and child != navigation:
			remove_child(child)
			child.queue_free()
	fighters.clear()
	targets.clear()
	health_bars.clear()
	hit_tweens.clear()
	hit_started.clear()
	result_screen = null
	mobile_controls = null
	finished = false
	combat_started = false
	fight_time = 0.0
	send_timer = 0.0
	pending_attack = -1
	pending_jump = false
	navigation.show()
	navigation.set_process_input(true)

func _setup_countdown() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 20
	add_child(overlay)
	countdown_label = Label.new()
	countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	countdown_label.position = position + ARENA.get_center() * scale - Vector2(180, 55)
	countdown_label.size = Vector2(360, 110)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.add_theme_font_size_override("font_size", 72)
	countdown_label.add_theme_constant_override("outline_size", 10)
	countdown_label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.04))
	overlay.add_child(countdown_label)

func _show_countdown(seconds: int) -> void:
	if combat_started:
		return
	if seconds > 0:
		countdown_label.text = str(seconds)
		countdown_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
	else:
		combat_started = true
		hud.combat_enabled = true
		countdown_label.text = "FIGHT!"
		countdown_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
		fight_time = 0.8

func _skill(index: int) -> void:
	if not finished and combat_started:
		pending_attack = index

func _update_players(players: Array) -> void:
	for i in 2:
		var p: Dictionary = players[i]
		var f: Siado = fighters[i]
		targets[i] = Vector2(p.x,p.y)
		f.facing = Vector2(p.fx,p.fy)
		f._face_left = f.facing.x < 0
		f.velocity = Vector2(p.dx,p.dy)*(260 if p.run else 140)
		f.height = float(p.height)
		f.vz = float(p.vz)
		var previous_energy := f.energy
		f.energy = float(p.energy)
		if f.energy < previous_energy:
			_play_hit_reaction(f)
			FLOATING_DAMAGE.show_damage(f, previous_energy - f.energy, Vector2(0, -128 - f.height))
		f._dead = f.energy <= 0
		health_bars[i].offset = Vector2(0, -110 - f.height)
		health_bars[i].update_energy(f.energy, 100.0)
		if i == you and is_instance_valid(new_hud):
			new_hud.update_energy(f.energy, 100.0)
	queue_redraw()

# Reacao exclusivamente visual; nao altera dano, posicao ou invulnerabilidade.
func _play_hit_reaction(f: Siado) -> void:
	var sprite: Sprite2D = f._sprite
	if not is_instance_valid(sprite):
		return
	if hit_tweens.has(f):
		var old: Tween = hit_tweens[f]
		if old.is_valid():
			old.kill()
	hit_started[f] = Time.get_ticks_msec()
	sprite.self_modulate = Color(1.0, 0.18, 0.18, 1.0)
	var tilt := -0.12 if f._face_left else 0.12
	sprite.rotation = tilt
	var tween := create_tween().bind_node(sprite).set_parallel(true)
	tween.tween_property(sprite, "self_modulate", Color.WHITE, HIT_DURATION)
	tween.tween_property(sprite, "rotation", 0.0, HIT_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hit_tweens[f] = tween

func _apply_hurt_pose(f: Siado) -> void:
	if not hit_started.has(f) or f._dead:
		return
	var age := float(Time.get_ticks_msec() - int(hit_started[f])) / 1000.0
	if age >= HIT_DURATION:
		hit_started.erase(f)
		return
	# Frafdo possui tres frames de dano na linha 6 (indice zero).
	# Maxxor nao possui animacao hurt declarada: usa inclinacao e cor.
	if f.get_script() == preload("res://creatures/frafdo/frafdo.gd"):
		f._sprite.frame = 24 + mini(int(age * 12.0), 2)
		f._sprite.flip_h = f._face_left

func _effect(m: Dictionary) -> void:
	var f: Siado = fighters[int(m.who)]
	var k := int(m.k)
	if int(m.who) == you and is_instance_valid(hud):
		hud._cd_left[k] = hud.skill_cooldowns[k]
	var direction := Vector2(m.fx,m.fy)
	var origin := Vector2(m.x,m.y)
	if k == 3:
		f._punch_timer = 0.3
		return
	f._cast_timer = 0.3
	var fx: Node2D
	if f is Siado and f.get_script() == preload("res://creatures/frafdo/frafdo.gd"):
		fx = preload("res://combat/frafdo/frafdo_skill.gd").new()
		fx.set("kind",k)
		fx.set("direction",direction)
		fx.position = origin + direction*30
	elif k == 0:
		fx = RockWave.new()
		fx.set("direction",direction)
		fx.position = origin + direction*40
	elif k == 1:
		fx = ShadowStrike.new()
		fx.set("direction",direction)
		fx.position = origin + direction*30
	else:
		fx = Lavalanche.new()
		fx.position = origin + direction*170
	add_child(fx)

func _draw() -> void:
	draw_rect(Rect2(-position / scale, Vector2(960, 540) / scale),Color(0.07,0.09,0.12))
	draw_rect(ARENA,Color(0.18,0.24,0.23))
	for x in range(64,912,32):
		draw_line(Vector2(x,80),Vector2(x,366),Color(1,1,1,0.06))
	for y in range(96,366,32):
		draw_line(Vector2(48,y),Vector2(912,y),Color(1,1,1,0.06))
	draw_rect(ARENA,Color(0.50,0.65,0.56),false,3)

func _exit_tree() -> void:
	socket.close()
