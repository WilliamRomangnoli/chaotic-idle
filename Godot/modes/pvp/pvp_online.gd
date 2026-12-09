extends Node2D
const TIBIA_DIM = preload("res://world/visual/tibia_dimensions.gd")
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")

const FLOATING_DAMAGE = preload("res://combat/shared/floating_damage.gd")
var training_minimap: Control
var world_chunks: Dictionary = {}
var world_tileset: TileSet
const LOCATIONS = preload("res://world/locations/location_catalog.gd")
var EXPLORE = LOCATIONS.map_script("cordac_falls")
var location_key := "cordac_falls"
var location_active := false
const ARENA := Rect2(0, 0, 1334, 750)
const CONFIG = preload("res://network/pvp_config.gd")
@export var training := false
var local_battle
var socket := WebSocketPeer.new()
var fighters: Array[CombatCreature] = []
const NEW_HUD = preload("res://ui/hud/creature_summary_hud.gd")
const HEALTH_BAR = preload("res://ui/hud/creature_health_bar.gd")
var new_hud: CanvasLayer
var enemy_hud: CanvasLayer
var health_bars: Array[Node2D] = []
var status: Label
var ping_label: Label
var ping_nonce: int = 0
var ping_sent_ms: int = -1
var ping_next_ms: int = 0
var ping_rtt: float = -1.0
var ping_jitter: float = 0.0
var ping_last_rtt: float = -1.0
var ping_timeouts: int = 0
const ATTACK_DB = preload("res://combat/rules/attack_database.gd")
var hud: BattleHud
var you := -1
var joined := false
var combat_started := false
var orb_layer: CanvasLayer
var orb_squeeze := false
var squeeze_frozen: Dictionary = {}
var orb_block := false
var orb_seconds := 0.0
var orb_timer: Label
var orb_selected := -1
var orb_confirm: Button
var orb_buttons: Array[Button] = []
const ORB_ATTACK_DB = preload("res://combat/rules/attack_database.gd")
var countdown_label: Label
var preparation: CanvasLayer
var preparation_timer: Label
var fight_time := 0.0
var finished := false
var result_screen: CanvasLayer
var result_pending_unavailable := false
var result_pending_requested := false
var round_generation := 0
var elapsed := 0.0
var send_timer := 0.0
var pending_attacks: Array[Dictionary] = []
var pending_jump := false
var targets: Array[Vector2] = []
const NET_STEP := 1.0 / 30.0
var net_samples: Array[Dictionary] = []
var net_clock := 0.0
var net_seq := 0
var net_pending: Array[Dictionary] = []
var net_local: Dictionary = {}
var net_correction := Vector2.ZERO
var net_cast := 0.0
var net_recoil := 0.0
var net_dash := 0.0
var net_events: Array[Dictionary] = []

var mobile_controls: Node2D
var navigation: CanvasLayer
var layer: CanvasLayer
var hit_tweens: Dictionary = {}
var hit_started: Dictionary = {}
var feedback_seen: Dictionary = {}
const HIT_DURATION := 0.30

func _ready() -> void:
	CombatCreature._ensure_actions()
	# Transformacao exclusivamente visual: coordenadas de rede intactas.
	var zoom := preload("res://combat/vfx/perspective.gd").WORLD_ZOOM if training else preload("res://combat/vfx/perspective.gd").ARENA_ZOOM
	scale = Vector2.ONE * zoom
	position = Vector2.ZERO
	layer = CanvasLayer.new()
	add_child(layer)
	status = Label.new()
	status.position = Vector2(90, 12)
	status.size = Vector2(760, 55)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 20)
	layer.add_child(status)
	status.text = "Conectando ao servidor..."
	var nav = preload("res://modes/pvp/battle_navigation.gd").new()
	nav.destination = "res://ui/menus/pvp_selection.tscn"
	nav.name = "BattleNavigation"
	add_child(nav)
	navigation = nav
	nav.surrender_requested.connect(_surrender)
	ping_label = _prep_label(layer, "PING --", Rect2(390, 55, 180, 22), 13)
	ping_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ping_label.add_theme_color_override("font_outline_color", Color.BLACK)
	ping_label.add_theme_constant_override("outline_size", 4)
	if training:
		var map_spec: Dictionary = LOCATIONS.MAPS[int(PlayerSession.selected_deck.locations[0])]
		location_key = str(map_spec.key)
		EXPLORE = preload("res://world/visual/rebuild_remastered/training_map.gd") if location_key == "cordac_falls" else LOCATIONS.map_script(location_key)
		scale = Vector2.ONE * TIBIA_DIM.WORLD_ZOOM
		y_sort_enabled = true
		world_tileset = EXPLORE.make_tileset()
		EXPLORE.update_chunks(self, world_chunks, (Vector2(2048,3955) if location_key == "cordac_falls" else Vector2(float(map_spec.spawns[0][0]), float(map_spec.spawns[0][1]))), world_tileset)
		ping_label.text = "PING 0 ms | LOCAL"
		ping_label.modulate = Color("75df91")
		ping_label.tooltip_text = "Modo Solo: simulacao local, sem conexao com o servidor."
		nav.destination = "res://ui/menus/deck_training_selection.tscn"
		local_battle = preload("res://modes/training/training_battle.gd").new()
		local_battle.setup(PlayerSession.selected_deck, _message)
		_setup_training_buttons()
		var console = preload("res://debug/attack_testing/attack_console.gd").new()
		console.battle = self
		add_child(console)
		var map_layer := CanvasLayer.new()
		map_layer.layer = 12
		add_child(map_layer)
		training_minimap = preload("res://ui/hud/training_minimap.gd").new()
		training_minimap.set("location_key", location_key)
		training_minimap.set("world_size", EXPLORE.SIZE)
		if location_key == "cordac_falls": training_minimap.set("map_override", preload("res://world/visual/rebuild_remastered/minimap.png"))
		map_layer.add_child(training_minimap)
		_follow_training_camera(1.0)
		return
	if socket.connect_to_url(CONFIG.URL) != OK:
		status.text = "Falha ao conectar. Verifique pvp_config.gd."
		finished = true

var collision_debug: Node2D
var collision_f7_down := false
var collision_debug_enabled := false

func _process(delta: float) -> void:
	if training or (location_active and location_key == "forest_of_life"):
		var pressed := Input.is_physical_key_pressed(KEY_F7)
		if pressed and not collision_f7_down:
			collision_debug_enabled = not collision_debug_enabled
		collision_f7_down = pressed
		if collision_debug_enabled and not is_instance_valid(collision_debug):
			if location_key == "forest_of_life":
				collision_debug = preload("res://world/locations/forest_of_life/collision_debug.gd").new()
			else:
				collision_debug = preload("res://debug/collision_overlay.gd").new()
				collision_debug.battle = self
			add_child(collision_debug)
		if is_instance_valid(collision_debug):
			collision_debug.visible = collision_debug_enabled
	elapsed += delta
	if training:
		local_battle.tick(delta)
	else:
		socket.poll()
		var state := socket.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN:
			if not joined:
				joined = true
				_send({"type":"join", "map_revision":"cordac-187", "catalog_version":preload("res://core/catalog_version.gd").VERSION, "name":PlayerSession.player_name, "deck":PlayerSession.selected_deck, "mode":PlayerSession.matchmaking_mode, "code":PlayerSession.private_code})
			while socket.get_available_packet_count() > 0:
				var msg = JSON.parse_string(socket.get_packet().get_string_from_utf8())
				if msg is Dictionary:
					_message(msg)
			_tick_ping()
		elif state == WebSocketPeer.STATE_CLOSED or (not joined and elapsed > 120.0):
			if is_instance_valid(ping_label):
				ping_label.text = "PING -- | OFFLINE"
				ping_label.modulate = Color("ef7777")
			if is_instance_valid(result_screen):
				result_screen.call("unavailable")
			elif finished:
				result_pending_unavailable = true
			if not finished:
				status.text = "Conexão encerrada. Volte e tente novamente."
			if is_instance_valid(preparation):
				preparation.hide()
			finished = true
			return
	if you < 0 or finished:
		return
	if orb_block:
		orb_seconds = maxf(0,orb_seconds-delta)
		if is_instance_valid(orb_layer): orb_layer.visible = orb_seconds <= 10.0
		if orb_seconds <= 10.0 and is_instance_valid(countdown_label): countdown_label.hide()
		if is_instance_valid(orb_timer): orb_timer.text = "%ds" % ceili(orb_seconds)
		pending_attacks.clear()
		pending_jump = false
		return
	if not combat_started:
		pending_attacks.clear()
		pending_jump = false
		return
	if fight_time > 0.0:
		fight_time -= delta
		if fight_time <= 0.0:
			countdown_label.hide()
	if Input.is_action_just_pressed("jump"):
		pending_jump = true
	send_timer += delta
	if send_timer >= (0.05 if training else NET_STEP):
		send_timer = 0.0 if training else fmod(send_timer, NET_STEP)
		var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var commands := pending_attacks.duplicate()
		pending_attacks.clear()
		var jump := pending_jump
		pending_jump = false
		if commands.is_empty():
			commands.append({"index": -1, "direction": Vector2.DOWN})
		for command in commands:
			var direction: Vector2 = command.direction
			_send({"type":"input", "x":v.x, "y":v.y, "run":Input.is_action_pressed("run"), "jump":jump, "attack":command.index, "aim_x":direction.x, "aim_y":direction.y, "aim_distance":command.get("distance",0.0), "hive_consent":command.get("hive_consent",false)})
			jump = false
	if not training and not net_samples.is_empty():
		_network_motion(delta)
	for i in fighters.size():
		var f: CombatCreature = fighters[i]
		if training or net_samples.is_empty():
			f.position = f.position.lerp(targets[i], minf(1.0, delta*20.0))
		f._cast_timer = maxf(0, f._cast_timer-delta)
		f._punch_timer = maxf(0, f._punch_timer-delta)
		f._update_animation(delta, f.velocity.length()>150)
		_apply_hurt_pose(f)
		if training and not PlayerSession.training_bot and i == 1:
			f._sprite.hide()

	if (training or location_active) and not fighters.is_empty():
		_follow_training_camera(delta)
	elif is_instance_valid(training_minimap) and fighters.size() >= 2 and you >= 0:
		training_minimap.call("update_positions", fighters[you].position, fighters[1-you].position, Rect2(-position / scale, get_viewport_rect().size / scale))

func _follow_training_camera(delta: float) -> void:
	EXPLORE.update_chunks(self, world_chunks, fighters[you].position, world_tileset)
	var view := get_viewport_rect().size
	var desired := view * Vector2(0.5, 0.55) - fighters[you].position * scale
	var minimum := view - Vector2(EXPLORE.SIZE) * scale
	desired = Vector2(clampf(desired.x, minf(0.0, minimum.x), 0.0), clampf(desired.y, minf(0.0, minimum.y), 0.0))
	position = position.lerp(desired, 1.0 - exp(-delta * 20.0))
	if is_instance_valid(training_minimap) and fighters.size() >= 2:
		training_minimap.call("update_positions", fighters[you].position, fighters[1-you].position, Rect2(-position / scale, view / scale))

func _send(msg: Dictionary) -> void:
	if training:
		local_battle.receive(msg)
		return
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		if msg.get("type") == "input":
			net_seq += 1
			msg["seq"] = net_seq
			# Only movement samples contribute to replay; multiple attacks in one frame do not.
			var stamp := Time.get_ticks_msec()
			var step := NET_STEP
			if not net_pending.is_empty() and int(net_pending.back().stamp) == stamp:
				step = 0.0
			net_pending.append({"seq":net_seq,"v":Vector2(msg.x,msg.y),"run":msg.run,"stamp":stamp,"dt":step})
			if net_pending.size() > 120: net_pending.pop_front()
			if int(msg.get("attack",-1)) == -1:
				msg.erase("aim_x")
				msg.erase("aim_y")
				msg.erase("aim_distance")
				msg.erase("attack")
			if not bool(msg.get("jump",false)): msg.erase("jump")
		socket.send_text(JSON.stringify(msg))

func _tick_ping() -> void:
	var now := Time.get_ticks_msec()
	if ping_sent_ms >= 0 and now - ping_sent_ms >= 5000:
		ping_sent_ms = -1
		ping_timeouts += 1
		ping_rtt = -1.0
		ping_last_rtt = -1.0
		ping_jitter = 0.0
		ping_label.text = "PING -- | SEM RESPOSTA"
		ping_label.modulate = Color("ef7777")
	if ping_sent_ms < 0 and now >= ping_next_ms:
		ping_nonce = (ping_nonce + 1) % 2147483647
		ping_sent_ms = now
		ping_next_ms = now + 2000
		_send({"type":"ping", "nonce":ping_nonce})

func _receive_pong(msg: Dictionary) -> void:
	if training or ping_sent_ms < 0 or int(msg.get("nonce", -1)) != ping_nonce:
		return
	var sample := float(Time.get_ticks_msec() - ping_sent_ms)
	ping_sent_ms = -1
	if ping_last_rtt >= 0.0:
		ping_jitter = lerpf(ping_jitter, absf(sample - ping_last_rtt), 0.25)
	ping_last_rtt = sample
	ping_rtt = sample if ping_rtt < 0.0 else lerpf(ping_rtt, sample, 0.35)
	ping_label.text = "PING %d ms" % roundi(ping_rtt)
	ping_label.modulate = Color("75df91") if ping_rtt < 80.0 else Color("f4cc65") if ping_rtt < 150.0 else Color("ef7777")
	ping_label.tooltip_text = "RTT: %d ms | Variacao: %d ms | Timeouts: %d" % [roundi(sample), roundi(ping_jitter), ping_timeouts]

func _message(msg: Dictionary) -> void:
	match msg.get("type", ""):
		"pong":
			_receive_pong(msg)
		"deck_error":
			status.text = "Deck recusado: " + str(msg.get("message", "Invalido")) + "\nVolte e edite o deck."
			finished = true
			socket.close()
		"private_waiting":
			status.text = "SALA PRIVADA: " + str(msg.get("code", "")) + "\nCompartilhe o codigo | Aguardando amigo..."
		"room_error":
			status.text = str(msg.get("message", "Sala indisponivel")) + "\nVolte e tente novamente."
			finished = true
			socket.close()
		"waiting":
			status.text = "Buscando adversário... (ESC ou menu para cancelar)"
		"match":
			if finished:
				_reset_round()
			you = int(msg.you)
			if not training:
				preload("res://world/visual/rebuild_remastered/training_map.gd").reset_trees()
				location_key = str(msg.get("location", "cordac_falls"))
				location_active = LOCATIONS.has_map(location_key) and bool(msg.get("world_map", false))
				scale = Vector2.ONE * preload("res://combat/vfx/perspective.gd").ARENA_ZOOM
				position = Vector2.ZERO
				y_sort_enabled = true
				if location_active:
					EXPLORE = preload("res://world/visual/rebuild_remastered/training_map.gd") if location_key == "cordac_falls" else LOCATIONS.map_script(location_key)
					if location_key == "forest_of_life": EXPLORE.reset_trees()
					scale = Vector2.ONE * TIBIA_DIM.WORLD_ZOOM
					y_sort_enabled = true
					world_tileset = EXPLORE.make_tileset()
				queue_redraw()
			navigation.call("set_surrender_available", true)
			for i in 2:
				var p: Dictionary = msg.players[i]
				var f: CombatCreature = preload("res://creatures/shared/creature_database.gd").instantiate(str(p.creature)) as CombatCreature
				f.energy = float(p.energy)
				f.position = Vector2(p.x,p.y)
				add_child(f)
				f.set_physics_process(false)
				f._sprite.scale = Vector2.ONE * CombatCreature.SPRITE_SCALE
				f._sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				if training and not PlayerSession.training_bot and i == 1:
					f._sprite.hide()
					var dummy_sprite := Sprite2D.new()
					dummy_sprite.name = "TrainingDummySprite"
					dummy_sprite.texture = preload("res://creatures/shared/dummy.png")
					dummy_sprite.scale = Vector2.ONE * (TIBIA_DIM.DUMMY_HEIGHT / 23.0)
					dummy_sprite.offset = Vector2(0,-11.5)
					f.add_child(dummy_sprite)
				fighters.append(f)
				targets.append(f.position)
				var bar = HEALTH_BAR.new()
				f.add_child(bar)
				bar.z_index = 20
				bar.offset = TIBIA_DIM.health_offset(f._sprite)
				bar.configure(str(p.name), i == you)
				health_bars.append(bar)
			hud = BattleHud.new()
			hud.combat_enabled = false
			hud.frafdo = msg.players[you].creature == "FRAFDO"
			hud.odu_bathax = msg.players[you].creature == "ODU_BATHAX"
			hud.mudeenu = msg.players[you].creature == "MUDEENU"
			hud.chaor = msg.players[you].creature == "CHAOR"
			add_child(hud)
			hud.skill_used.connect(_skill)
			hud.mugic_used.connect(_mugic)
			hud.passive_used.connect(_passive)
			hud.gear_used.connect(_gear)
			hud.training_mechanics = true
			hud.configure_aim(fighters[you], true)
			hud.aim_target = fighters[1-you]
			# O placar superior substitui o painel de energia original.
			hud.get_child(0).get_child(0).hide()
			hud.compact_desktop_actions()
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
			new_hud.configure_layout(false, PlayerSession.is_touch_device())
			new_hud.set_creature(str(msg.players[you].creature))
			enemy_hud = NEW_HUD.new()
			add_child(enemy_hud)
			enemy_hud.configure_layout(true, PlayerSession.is_touch_device(), training and fighters[1-you].has_node("TrainingDummySprite"))
			enemy_hud.set_creature(str(msg.players[1-you].creature))
			if not training:
				var map_layer := CanvasLayer.new()
				map_layer.layer = 12
				add_child(map_layer)
				training_minimap = preload("res://ui/hud/training_minimap.gd").new()
				training_minimap.set("arena_mode", not location_active)
				training_minimap.set("location_key", location_key)
				training_minimap.set("is_pvp", true)
				training_minimap.set("world_size", EXPLORE.SIZE if location_active else ARENA.size)
				map_layer.add_child(training_minimap)
			status.position = Vector2(680, 55)
			status.size = Vector2(270, 45)
			status.add_theme_font_size_override("font_size", 14)
			ping_label.position = Vector2(745, 100)
			_update_players(msg.players)
			_setup_deck_debug(msg.get("attack_deck", {}))
			if training or location_active:
				_follow_training_camera(1.0)
			_setup_countdown()
			if not training: _setup_preparation(msg)
			_show_countdown(int(msg.get("countdown", 0)))
		"state":
			if you >= 0 and not finished:
				_update_players(msg.players)
				if not training:
					if location_key == "cordac_falls": preload("res://world/visual/rebuild_remastered/training_map.gd").sync_trees(msg.get("trees",[]))
					elif location_key == "forest_of_life": EXPLORE.sync_trees(msg.get("trees",[]))
					_network_snapshot(msg)
				_show_countdown(int(msg.get("countdown", 0)))
				status.text = ("TREINO | " + LOCATIONS.title(location_key).to_upper()) if training else "%s  |  %ds" % [LOCATIONS.title(location_key).to_upper(), int(msg.remaining)]
		"orb_open":
			orb_squeeze = msg.get("mode", "") == "squeeze"
			_show_countdown(0)
			orb_block = true
			hud.combat_enabled = false
			orb_seconds = float(msg.get("seconds",10.8))
			if orb_squeeze:
				for child in get_children():
					if child is Node2D or child == hud:
						squeeze_frozen[child] = child.process_mode
						child.process_mode = Node.PROCESS_MODE_DISABLED
			_show_orb(msg.get("cards",[]))
		"orb_wait":
			_show_orb([])
		"orb_close":
			orb_block = false
			for child in squeeze_frozen:
				if is_instance_valid(child): child.process_mode = squeeze_frozen[child]
			squeeze_frozen.clear()
			if orb_squeeze:
				net_samples.clear()
				net_pending.clear()
			if is_instance_valid(orb_layer): orb_layer.queue_free()
			orb_layer = null
			hud.combat_enabled = true
			countdown_label.hide()
		"attack_deck":
			_update_deck_debug(msg)
		"counter_window":
			if is_instance_valid(hud):
				status.text = "OVERWORLD: V / PASSIVA"
				var notice := Label.new()
				notice.text = "ANULAR: V / PASSIVA (1s)"
				notice.position = Vector2(310, 110)
				layer.add_child(notice)
				get_tree().create_timer(float(msg.get("seconds", 1.0))).timeout.connect(notice.queue_free)
		"counter_success":
			var notice := Label.new()
			notice.text = "HABILIDADE ANULADA"
			notice.position = Vector2(310, 90)
			layer.add_child(notice)
			get_tree().create_timer(1.0).timeout.connect(notice.queue_free)
		"passive_result":
			if is_instance_valid(hud):
				if hud.passive_pending:
					hud.passive_pending = false
					hud.mugic_pending = maxi(0, hud.mugic_pending - 1)
				hud.set_mugic_count(int(msg.get("mugic", 0)))
		"mugic_result":
			if is_instance_valid(hud):
				var slot := int(msg.get("slot", -1))
				if slot >= 0 and slot < 3 and hud.mugic_pending_slots[slot]:
					hud.mugic_pending_slots[slot] = false
					hud.mugic_pending = maxi(0, hud.mugic_pending - hud.mugic_cost(slot))
				hud.mugic_spent = msg.get("mugic_spent", hud.mugic_spent)
				hud.set_mugic_count(int(msg.get("mugic", 0)))
		"passive_cast":
			if you >= 0 and not finished:
				var index := int(msg.get("who", -1))
				if index >= 0 and index < fighters.size():
					var aura = preload("res://combat/shared/passive_aura.gd").new()
					fighters[index].add_child(aura)
		"mugic_cast":
			if you >= 0 and not finished:
				var actor: CombatCreature = fighters[int(msg.who)]
				if actor.has_method("play_mugic"):
					actor.call("play_mugic")
				else:
					actor._cast_timer = 0.65
				if not training and int(msg.who) == you:
					net_cast = maxf(net_cast, 0.30)
					net_dash = 0.0
		"attack":
			if you >= 0 and not finished:
				if not training and int(msg.who) != you and msg.has("server_time") and not net_samples.is_empty():
					net_events.append(msg)
				else:
					_effect(msg)
					if not training and int(msg.who) == you:
						net_cast = maxf(net_cast, _network_pause(int(msg.get("card",-1))))
						net_dash = 0.0
		"projectile_intercept":
			if training and not finished:
				_effect(msg)
			elif not finished:
				if int(msg.who) != you and not net_samples.is_empty():
					net_events.append(msg)
				else:
					_effect(msg)
		"training_intercept":
			if training:
				for child in get_children():
					if child.is_in_group("training_dummy_projectile"):
						child.hide()
						child.queue_free()
				preload("res://combat/vfx/vfx_manager.gd").dissipate(self, Vector2(float(msg.x), float(msg.y)), "neutral", "intercepted")
				var explosion: Sprite2D = Sprite2D.new()
				explosion.texture = preload("res://combat/shared/deck_sprites/intercept_explosion.png")
				explosion.hframes = 8
				explosion.position = Vector2(float(msg.x), float(msg.y))
				explosion.z_index = 60
				add_child(explosion)
				var animation: Tween = explosion.create_tween()
				for frame_index in range(1, 8):
					animation.tween_interval(0.07)
					animation.tween_callback(explosion.set.bind("frame", frame_index))
				animation.tween_interval(0.07)
				animation.tween_callback(explosion.queue_free)
		"result":
			if finished:
				return
			finished = true
			pending_attacks.clear()
			pending_jump = false
			if is_instance_valid(preparation):
				preparation.hide()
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
				navigation.call("close_menu")
				navigation.hide()
			for f in fighters:
				f.velocity = Vector2.ZERO
				f._update_animation(0.0, false)
			var winner := int(msg.winner)
			status.text = "BATTLE COMPLETED"
			var reason := str(msg.get("reason", ""))
			if reason == "energia":
				var generation := round_generation
				for i in fighters.size():
					if fighters[i].energy <= 0.0:
						_play_defeat(i)
				var defeat_delay := 1.8
				for f in fighters:
					if bool(f.get_meta("abyss_fall",false)): defeat_delay = 2.6
				await get_tree().create_timer(defeat_delay).timeout
				if generation != round_generation or not is_inside_tree():
					return
			_show_result(winner, reason)
		"rematch_requested":
			if is_instance_valid(result_screen):
				result_screen.call("opponent_requested")
			else:
				result_pending_requested = true
		"rematch_unavailable":
			if is_instance_valid(result_screen):
				result_screen.call("unavailable")
			else:
				result_pending_unavailable = true

func _show_result(winner: int, reason: String) -> void:
	var result = preload("res://ui/menus/battle_result.gd").new()
	result.outcome = 0 if winner == -1 else (1 if winner == you else -1)
	result.reason = reason
	result.training = training
	add_child(result)
	result_screen = result
	if training:
		result.rematch_requested.connect(func(): get_tree().call_deferred("reload_current_scene"))
	else:
		result.rematch_requested.connect(func(): _send({"type":"rematch"}))
	result.exit_requested.connect(func(): _send({"type":"leave_result"}))
	if result_pending_unavailable:
		result.call("unavailable")
	elif result_pending_requested:
		result.call("opponent_requested")

func _play_defeat(index: int) -> void:
	var f: CombatCreature = fighters[index]
	var sprite: Sprite2D = f._sprite
	if training and not PlayerSession.training_bot and index == 1:
		f._sprite.hide()
		sprite = f.get_node_or_null("TrainingDummySprite") as Sprite2D
	if not is_instance_valid(sprite):
		return
	f.show()
	sprite.show()
	if hit_tweens.has(f):
		var old: Tween = hit_tweens[f]
		if old.is_valid(): old.kill()
	if index < health_bars.size(): health_bars[index].hide()
	if bool(f.get_meta("abyss_fall",false)):
		# Use authoritative foot position, not the interpolated render position.
		f.position = targets[index]
		f.velocity = Vector2.ZERO
		f._dead = true
		f.z_index = 20
		var start := f.position
		var inward := (Vector2(2048,1455) - start).normalized()
		var fall := create_tween()
		fall.tween_method(func(t: float):
			if not is_instance_valid(f) or not is_instance_valid(sprite): return
			if sprite == f._sprite:
				f._update_animation(maxf(0.0, t - float(f.get_meta("abyss_anim_progress", 0.0))) * 0.65, false)
				f.set_meta("abyss_anim_progress", t)
				# Animation V2 resets scale every frame; apply shrink afterwards.
				sprite.scale *= lerpf(1.0, 0.55, t)
			f.position = start + inward * 52.0 * t
		, 0.0, 1.0, 0.65)
		fall.tween_callback(func():
			if not is_instance_valid(f) or not is_instance_valid(sprite): return
			var abyss_fx = preload("res://combat/shared/defeat_fx.gd").new()
			abyss_fx.sprite = sprite
			f.add_child(abyss_fx)
			var shrink := create_tween()
			shrink.tween_property(sprite, "scale", sprite.scale * 0.18, 1.35)
		)
		return
	var fx = preload("res://combat/shared/defeat_fx.gd").new()
	fx.sprite = sprite
	f.add_child(fx)

func _reset_round() -> void:
	preload("res://combat/vfx/ground_effects.gd").clear(self)
	round_generation += 1
	result_pending_unavailable = false
	result_pending_requested = false
	for child in get_children():
		if child != layer and child != navigation:
			remove_child(child)
			child.queue_free()
	world_chunks.clear()
	fighters.clear()
	targets.clear()
	net_samples.clear()
	net_pending.clear()
	net_events.clear()
	net_local.clear()
	net_clock = 0.0
	net_seq = 0
	net_correction = Vector2.ZERO
	net_cast = 0.0
	net_recoil = 0.0
	net_dash = 0.0
	health_bars.clear()
	hit_tweens.clear()
	hit_started.clear()
	feedback_seen.clear()
	result_screen = null
	mobile_controls = null
	finished = false
	combat_started = false
	orb_block = false
	orb_layer = null
	fight_time = 0.0
	send_timer = 0.0
	pending_attacks.clear()
	pending_jump = false
	navigation.call("close_menu")
	navigation.call("set_surrender_available", false)
	navigation.show()
	navigation.set_process_input(true)

func _setup_countdown() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 20
	add_child(overlay)
	countdown_label = Label.new()
	countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	countdown_label.position = get_viewport_rect().size * 0.5 - Vector2(180, 55) if training or location_active else position + ARENA.get_center() * scale - Vector2(180, 55)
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
		if is_instance_valid(preparation_timer):
			preparation_timer.text = "COMBATE EM %d" % seconds
		countdown_label.text = str(seconds)
		countdown_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
	else:
		if is_instance_valid(preparation):
			preparation.hide()
		combat_started = true
		hud.combat_enabled = true
		countdown_label.text = "FIGHT!"
		countdown_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
		fight_time = 0.8

func _gear() -> void:
	if not finished and combat_started and not orb_block:
		_send({"type":"gear"})

func _passive() -> void:
	if not finished and combat_started and not orb_block:
		_send({"type": "passive"})

func _mugic(index: int) -> void:
	if not finished and combat_started and not orb_block:
		_send({"type": "mugic", "slot": index})

var hive_dialog: ConfirmationDialog
func _skill(index: int) -> void:
	if index < hud.attack_hand.size() and ATTACK_DB.CARDS.get(hud.attack_hand[index], {}).get("effects", {}).get("hive_call", false):
		if is_instance_valid(hive_dialog): return
		hive_dialog = ConfirmationDialog.new()
		hive_dialog.title = "Hive Call"
		hive_dialog.dialog_text = "Gastar 1 Mugic para ativar Hive por 15 segundos?"
		hive_dialog.ok_button_text = "Ativar"
		hive_dialog.cancel_button_text = "Sem gastar"
		add_child(hive_dialog)
		var card: int = hud.attack_hand[index]
		hive_dialog.confirmed.connect(_finish_hive_choice.bind(index,card,true))
		hive_dialog.canceled.connect(_finish_hive_choice.bind(index,card,false))
		hive_dialog.popup_centered()
		return
	_queue_skill(index)

func _finish_hive_choice(index: int, card: int, consent: bool) -> void:
	if is_instance_valid(hive_dialog):
		hive_dialog.queue_free()
		hive_dialog = null
	if index < hud.attack_hand.size() and hud.attack_hand[index] == card:
		_queue_skill(index, consent)

func _queue_skill(index: int, consent: bool = false) -> void:
	if not finished and combat_started and not orb_block:
		var direction: Vector2 = hud.aim_direction.normalized()
		if direction == Vector2.ZERO:
			direction = Vector2.DOWN
		pending_attacks.append({"index": index, "direction": direction, "distance": hud.aim_distance, "hive_consent":consent})

func _update_players(players: Array) -> void:
	for i in 2:
		var p: Dictionary = players[i]
		var f: CombatCreature = fighters[i]
		targets[i] = Vector2(p.x,p.y)
		if f.has_method("set_invisible_strike"):
			var hidden := bool(p.get("strike_ready", false)) and float(p.energy) > 0.0
			f.set_invisible_strike(hidden)
			f.visible = not hidden or i == you
			f._update_animation(0.0, false)
		if training or p.has("status_effects"):
			var status_hidden := false
			for effect in p.get("status_effects", []):
				if effect.kind == "invisibility": status_hidden = true
			f.visible = (not status_hidden and (not bool(p.get("strike_ready", false)) or not f.has_method("set_invisible_strike"))) or i == you
		var blind_label := f.get_node_or_null("RustBlind") as Label
		if blind_label == null:
			blind_label = Label.new()
			blind_label.name = "RustBlind"
			blind_label.text = "BLIND"
			blind_label.position = Vector2(-35,-115)
			blind_label.z_index = 80
			blind_label.add_theme_color_override("font_color",Color(1.0,0.73,0.40))
			blind_label.add_theme_constant_override("outline_size",4)
			f.add_child(blind_label)
		blind_label.visible = bool(p.get("blind",false))
		var stunned := false
		var rooted := false
		for effect in p.get("status_effects", []):
			if effect.kind == "stun": stunned = true
			if effect.kind == "root": rooted = true
		var stun_label := f.get_node_or_null("VineStun") as Label
		if stun_label == null:
			stun_label = Label.new()
			stun_label.name = "VineStun"
			stun_label.text = "STUN"
			stun_label.add_theme_font_size_override("font_size", 18)
			stun_label.add_theme_color_override("font_outline_color", Color(0.10,0.08,0.03,1.0))
			stun_label.position = Vector2(-35,-115)
			stun_label.z_index = 80
			stun_label.add_theme_color_override("font_color",Color(1.0,0.88,0.35))
			stun_label.add_theme_constant_override("outline_size",4)
			f.add_child(stun_label)
		stun_label.position = Vector2(-35, -137 if blind_label.visible else -115)
		stun_label.text = "STUN / ROOT" if stunned and rooted else ("STUN" if stunned else "ROOT")
		stun_label.visible = (stunned or rooted) and f.visible
		if i == you and is_instance_valid(hud):
			hud.combat_enabled = combat_started and not finished and not orb_block and not stunned
			if stunned:
				pending_attacks.clear()
			if stunned or rooted:
				pending_jump = false
		f.facing = Vector2(p.fx,p.fy)
		f._face_left = f.facing.x < 0
		f.velocity = Vector2.ZERO if stunned or rooted or bool(p.get("cast_locked",false)) else Vector2(p.dx,p.dy)*(260 if p.run else 140)*float(p.get("movement_multiplier",1.0))
		var next_dash_cd := float(p.get("dash_cd", 0.0))
		if next_dash_cd > f.dash_cooldown + 0.5 and f.has_method("play_dash_visual") and (f.get_script().resource_path.ends_with("combat_creature.gd") or f.get_script().resource_path.ends_with("chaor.gd") or f.get_script().resource_path.ends_with("mudeenu.gd") or f.get_script().resource_path.ends_with("odu_bathax.gd")):
			f.play_dash_visual(Vector2(p.get("dash_x", 0.0), p.get("dash_y", 0.0)))
		f.dash_cooldown = next_dash_cd
		if float(p.get("dash_left", 0.0)) > 0.0 and float(p.get("movement_multiplier",1.0)) > 0.0:
			f.velocity = Vector2(p.get("dash_x", 0.0), p.get("dash_y", 0.0)) * CombatCreature.DASH_SPEED
		f.height = float(p.height)
		f.vz = float(p.vz)
		var previous_energy := f.energy
		f.energy = float(p.energy)
		if f.energy < previous_energy:
			_play_hit_reaction(f)
			if f.visible:
				FLOATING_DAMAGE.show_damage(f, 1000.0 if bool(p.get("abyss_fall",false)) else previous_energy - f.energy, health_bars[i].offset + Vector2(0, -18))
		elif f.energy > previous_energy and combat_started and f.visible:
			FLOATING_DAMAGE.show_heal(f, f.energy - previous_energy, health_bars[i].offset + Vector2(0, -18))
		for event in p.get("feedback", []):
			var seq: int = int(event.get("seq", 0))
			if seq <= int(feedback_seen.get(i, 0)): continue
			feedback_seen[i] = seq
			if not combat_started or not f.visible: continue
			var hit_card_id := int(event.get("card", -1))
			if hit_card_id == 44:
				for rear_layer in [true, false]:
					var wrap = preload("res://combat/vfx/elements/earth/vine_snare_premium.gd").new()
					wrap.capture = true
					wrap.hold_time = 2.0 if rooted else 0.95
					wrap.rear = rear_layer
					wrap.victim = f
					wrap.position = f.position
					add_child(wrap)
			if hit_card_id == 5:
				var lava_nearest: Node2D = null
				var lava_best := INF
				var lava_at := to_global(Vector2(float(event.get("x",p.x)),float(event.get("y",p.y))))
				for child in get_children():
					if not child is Lavalanche or child.is_queued_for_deletion(): continue
					if child.target != f or child.landed: continue
					var dist: float = child.to_global(child.tip()).distance_squared_to(lava_at)
					if dist < lava_best:
						lava_best = dist
						lava_nearest = child
				if is_instance_valid(lava_nearest): lava_nearest.confirm_hit(lava_at)
			if hit_card_id >= 52 and ATTACK_PARAMS.kind(hit_card_id) in ["homing", "projectile"]:
				var data: Dictionary = ATTACK_DB.CARDS.get(hit_card_id, {})
				if str(data.get("key", "")) == "fearocity":
					var hit_at: Vector2 = Vector2(p.x, p.y)
					if event.get("x") != null and event.get("y") != null:
						hit_at = Vector2(float(event.x), float(event.y))
					var hit_global: Vector2 = to_global(hit_at)
					var nearest: Node2D = null
					var nearest_distance: float = INF
					for child in get_children():
						if not child.has_method("confirm_fearocity_hit") or child.is_queued_for_deletion(): continue
						if child.card != hit_card_id or child.target != f: continue
						if not is_instance_valid(child.fear_fx) or child.fear_fx.confirmed: continue
						var distance: float = child.fearocity_hit_position().distance_squared_to(hit_global)
						if distance < nearest_distance:
							nearest_distance = distance
							nearest = child
					if is_instance_valid(nearest): nearest.confirm_fearocity_hit(hit_global)
				elif str(data.get("key", "")) != "sludge_gush":
					var at := Vector2(p.x, p.y)
					if event.get("x") != null and event.get("y") != null:
						at = Vector2(float(event.x), float(event.y))
					var manager = preload("res://combat/vfx/vfx_manager.gd")
					if str(data.get("key", "")) == "flame_orb":
						var closest: Node2D = null
						var best_distance := INF
						for child in get_children():
							if not child.has_method("finish_confirmed_hit") or child.is_queued_for_deletion(): continue
							if child.card != hit_card_id or child.target != f: continue
							var distance: float = child.to_global(child._projectile_ground()).distance_squared_to(to_global(at))
							if distance < best_distance:
								best_distance = distance
								closest = child
						if is_instance_valid(closest): closest.finish_confirmed_hit()
						manager.dissipate(self, at, "flame_orb", "hit")
					else:
						manager.dissipate(self, at, manager.element_for_card(data), "hit")
					var surface := preload("res://world/visual/ground_surface.gd").classify(at, (training or location_active) and EXPLORE == preload("res://world/visual/rebuild_remastered/training_map.gd"))
					preload("res://combat/vfx/ground_effects.gd").spawn(self, at, manager.element_for_card(data), Vector2.ZERO, surface)
			var offset: Vector2 = health_bars[i].offset + Vector2(0, -35)
			if bool(event.get("zero", false)):
				FLOATING_DAMAGE.show_text(f, "0", Color.LIGHT_GRAY, health_bars[i].offset + Vector2(0, -18), 22)
			for label in event.get("labels", []):
				var value: String = str(label)
				var tint := Color(0.78, 0.48, 1.0) if value.ends_with("-25") else Color(1.0, 0.78, 0.30)
				FLOATING_DAMAGE.show_text(f, value, tint, offset)
				offset.y -= 19.0
		f.set_meta("abyss_fall", bool(p.get("abyss_fall",false)))
		f._dead = f.energy <= 0
		var visual_sprite: Sprite2D = f.get_node_or_null("TrainingDummySprite") as Sprite2D
		if visual_sprite == null: visual_sprite = f._sprite
		health_bars[i].offset = TIBIA_DIM.health_offset(visual_sprite)
		health_bars[i].update_energy(f.energy, float(p.get("max_energy", 100)))
		if i == you and is_instance_valid(new_hud):
			new_hud.update_energy(f.energy, float(p.get("max_energy", 100)))
			var count := int(p.get("mugic", 0))
			hud.deck_mugic_slots = p.get("mugic_slots", [])
			hud.mugic_spent = p.get("mugic_spent", hud.mugic_spent)
			hud.set_mugic_count(count)
			new_hud.update_mugic(count)
			new_hud.set_battlegear(str(p.get("battlegear", "")), str(p.get("gear_state", "active")))
			new_hud.update_effective(p)
			hud.update_gear(p)
		elif i != you and is_instance_valid(enemy_hud):
			enemy_hud.update_energy(f.energy, float(p.get("max_energy", 100)))
			enemy_hud.update_mugic(int(p.get("mugic", 0)))
			enemy_hud.set_battlegear(str(p.get("battlegear", "")), str(p.get("gear_state", "active")))
			enemy_hud.update_effective(p)
	queue_redraw()

# Reacao exclusivamente visual; nao altera dano, posicao ou invulnerabilidade.
func _play_hit_reaction(f: CombatCreature) -> void:
	var sprite: Sprite2D = f._sprite
	if training and not PlayerSession.training_bot and f == fighters[1]:
		sprite = f.get_node_or_null("TrainingDummySprite") as Sprite2D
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

func _apply_hurt_pose(f: CombatCreature) -> void:
	if training and not PlayerSession.training_bot and f == fighters[1]:
		return
	if not hit_started.has(f) or f._dead:
		return
	var age := float(Time.get_ticks_msec() - int(hit_started[f])) / 1000.0
	if age >= HIT_DURATION:
		hit_started.erase(f)
		return
	# Frafdo possui tres frames de dano na linha 6 (indice zero).
	# Maxxor nao possui animacao hurt declarada: usa inclinacao e cor.
	if f.has_method("play_hurt_visual"):
		f.play_hurt_visual(age)
	elif f.get_script() == preload("res://creatures/chaor/chaor.gd"):
		f._sprite.frame = 18 + mini(int(age * 12.0), 2)
	elif f.get_script() == preload("res://creatures/frafdo/frafdo.gd"):
		f._sprite.frame = 24 + mini(int(age * 12.0), 2)
		f._sprite.flip_h = f._face_left

func _effect(m: Dictionary) -> void:
	if m.get("type", "") == "projectile_intercept":
		for child in get_children():
			if child.has_meta("cast_time") and int(child.get_meta("cast_who", -1)) == int(m.who) and absf(float(child.get_meta("cast_time")) - float(m.cast_time)) < 0.000001:
				child.hide()
				child.queue_free()
		preload("res://combat/vfx/vfx_manager.gd").dissipate(self, Vector2(float(m.x), float(m.y)), "neutral", "intercepted")
		var explosion := Sprite2D.new()
		explosion.texture = preload("res://combat/shared/deck_sprites/intercept_explosion.png")
		explosion.hframes = 8
		explosion.position = Vector2(float(m.x), float(m.y))
		explosion.z_index = 60
		add_child(explosion)
		var animation := explosion.create_tween()
		for frame_index in range(1, 8):
			animation.tween_interval(0.07)
			animation.tween_callback(explosion.set.bind("frame", frame_index))
		animation.tween_interval(0.07)
		animation.tween_callback(explosion.queue_free)
		return
	var f: CombatCreature = fighters[int(m.who)]
	if f.has_method("set_invisible_strike") and ATTACK_PARAMS.kind(int(m.get("card", -1))) != "heal":
		f.set_invisible_strike(false)
		f.show()
	var k := int(m.k)
	if int(m.who) == you and is_instance_valid(hud):
		hud._cd_left[k] = hud.cooldown_for_card(k, int(m.get("card", -1)))
	var direction := Vector2(m.fx,m.fy)
	var origin := Vector2(m.x,m.y)
	f.facing = direction
	f._face_left = direction.x < 0.0
	if bool(m.get("miss",false)):
		FLOATING_DAMAGE.show_text(f,"MISS",Color(1.0,0.75,0.45),Vector2(0,-85))
		if k == 3: f._punch_timer = 0.3
		else: f._cast_timer = 0.3
		return
	if k == 3:
		f._punch_timer = 0.3
		return
	f._cast_timer = 0.3
	var card := int(m.get("card", -1))
	if card < 0:
		push_warning("PvP: evento attack sem identificador de carta: " + str(m))
	var visual_key := str(ATTACK_DB.CARDS.get(card, {}).get("key", ""))
	var fx: Node2D
	if card >= 52 and ATTACK_DB.CARDS.has(card):
		var generic = preload("res://combat/shared/generic_attack_visual.gd").new()
		generic.card = card
		generic.direction = direction.normalized()
		generic.ground_distance = float(m.get("aim_distance", ATTACK_PARAMS.ground_range(card)))
		generic.caster = f
		generic.target = fighters[1-int(m.who)]
		generic.position = origin
		if m.has("server_time"):
			generic.set_meta("cast_time", float(m.server_time))
			generic.set_meta("cast_who", int(m.who))
		add_child(generic)
		return
	if visual_key == "flash_mend" and not f.visible:
		return
	if visual_key in ["quick_exit","shriek_shock","spirit_gust","flashwarp","flash_mend","vine_snare","flash_kick","inferno_gust","lightning_burst","rustoxic","torrent_of_flame","rip_tide","allmageddon"]:
		var custom_fx = preload("res://combat/shared/attack_effects.gd").new()
		custom_fx.card = card
		custom_fx.training_mechanics = true
		custom_fx.direction = direction.normalized()
		custom_fx.ground_distance = float(m.get("aim_distance", ATTACK_PARAMS.ground_range(card)))
		custom_fx.caster = f
		custom_fx.target = fighters[1-int(m.who)]
		custom_fx.position = origin
		if visual_key == "spirit_gust":
			custom_fx.position += direction * 30.0
		elif visual_key == "allmageddon":
			custom_fx.position += direction * custom_fx.ground_distance
		elif visual_key in ["lightning_burst","torrent_of_flame"]:
			custom_fx.position += direction * custom_fx.ground_distance
		elif visual_key == "flashwarp":
			custom_fx.position += direction * 30.0
		if m.has("server_time"):
			custom_fx.set_meta("cast_time", float(m.server_time))
			custom_fx.set_meta("cast_who", int(m.who))
		add_child(custom_fx)
		if training and not PlayerSession.training_bot and int(m.who) == 1 and visual_key == "spirit_gust":
			custom_fx.add_to_group("training_dummy_projectile")
		print("PvP FX: ", ATTACK_DB.card_name(card), " | jogador ", int(m.who))
		return
	if visual_key == "power_pulse":
		for j in range(7):
			var stone = preload("res://combat/effects/legacy_attack_effect.gd").new()
			stone.kind = 2
			stone.direction = direction.rotated(deg_to_rad(-30.0 + j * 10.0))
			stone.position = origin + stone.direction * 30.0
			add_child(stone)
		return
	if visual_key == "rock_wave":
		if training and int(m.who) == you and _debug_rock_v2_slots.has(k):
			fx = preload("res://combat/effects/rock_wave_v2.gd").new()
		else:
			fx = RockWave.new()

		fx.set("direction",direction)
		fx.position = origin + direction*40
	elif visual_key == "shadow_strike":
		fx = ShadowStrike.new()
		fx.set("direction",direction)
		fx.position = origin + direction*30
	elif visual_key == "lavalanche":
		f._cast_timer = 1.75
		fx = Lavalanche.new()
		fx.position = origin
		fx.heading = direction.normalized()
		fx.caster = f
		fx.target = fighters[1-int(m.who)]
	else:
		fx = preload("res://combat/effects/legacy_attack_effect.gd").new()
		fx.set("kind",1 if visual_key == "skeletal_strike" else 0)
		if visual_key == "ektoplasm":
			fx.set("target",fighters[1-int(m.who)])
		fx.set("direction",direction)
		fx.position = origin + direction*30
	if m.has("server_time"):
		fx.set_meta("cast_time", float(m.server_time))
		fx.set_meta("cast_who", int(m.who))
	add_child(fx)

func _draw() -> void:
	if training or location_active:
		pass
	else:
		draw_rect(ARENA, Color(0.18, 0.24, 0.23))
		for x in range(0, 1334, 32):
			draw_line(Vector2(x, 0), Vector2(x, 750), Color(1, 1, 1, 0.06))
		for y in range(0, 750, 32):
			draw_line(Vector2(0, y), Vector2(1334, y), Color(1, 1, 1, 0.06))

func _exit_tree() -> void:
	socket.close()


func _prep_label(parent: Node, value: String, rect: Rect2, font_size: int, tint: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _prep_card(parent: Control, path: String, rect: Rect2) -> void:
	var card := TextureRect.new()
	card.texture = load(path) as Texture2D
	card.position = rect.position
	card.size = rect.size
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(card)

func _setup_preparation(msg: Dictionary) -> void:
	preparation = CanvasLayer.new()
	preparation.layer = 21
	add_child(preparation)
	var panel := ColorRect.new()
	panel.color = Color("101923")
	panel.size = Vector2(960, 540)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preparation.add_child(panel)
	var gold := Color("e4c17a")
	_prep_label(panel, "PREPARAÇÃO DA BATALHA", Rect2(0, 12, 960, 40), 30, gold)
	for i in 2:
		var p: Dictionary = msg.players[i]
		var x := 55.0 if i == you else 685.0
		_prep_label(panel, str(p.name), Rect2(x-35, 58, 255, 30), 19)
		_prep_card(panel, "res://ui/menus/deck_cards/" + str(p.creature).to_lower() + ".png", Rect2(x, 94, 220, 308))
		_prep_label(panel, "%s  |  %d ENERGY" % [p.creature, int(p.energy)], Rect2(x-20, 405, 260, 32), 19)
	_prep_card(panel, str(LOCATIONS.spec(location_key).get("card_art", "")), Rect2(325, 100, 310, 222))
	_prep_label(panel, LOCATIONS.title(location_key).to_upper(), Rect2(300, 62, 360, 32), 24, gold)
	_prep_label(panel, "+5 ENERGY para maior Poder" if location_key == "forest_of_life" else ("+5 ENERGY para OverWorld" if location_key == "cordac_falls" else LOCATIONS.title(location_key)), Rect2(285, 330, 390, 30), 17)
	var first := int(msg.get("initiative", -1))
	var initiative_text := "Iniciativa: Sabedoria" if location_key == "forest_of_life" else ("Iniciativa: OverWorld" if location_key == "cordac_falls" else "Iniciativa: " + str(LOCATIONS.spec(location_key).get("initiative", "")).capitalize())
	if first >= 0 and first < msg.players.size():
		initiative_text += "\n" + str(msg.players[first].name)
	_prep_label(panel, initiative_text, Rect2(285, 366, 390, 65), 19, gold)
	preparation_timer = _prep_label(panel, "COMBATE EM 8", Rect2(0, 458, 960, 60), 36, gold)


func _setup_deck_debug(data: Dictionary) -> void:
	_update_deck_debug(data)

func _update_deck_debug(data: Dictionary) -> void:
	if is_instance_valid(hud):
		hud.set_attack_hand(data.get("hand", []))

func _surrender() -> void:
	if finished or you < 0:
		return
	_send({"type":"surrender"})

func _setup_training_buttons() -> void:
	var touch := PlayerSession.is_touch_device()
	var controls: Container
	if touch:
		controls = HBoxContainer.new()
		controls.position = Vector2(205, 155)
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 3)
		controls = grid
		controls.position = Vector2(8, 454)
	layer.add_child(controls)
	for title in (["Reiniciar"] if PlayerSession.training_bot else ["-30 HP", "Restaurar", "Reiniciar", "Testar anulação", "Dummy"]):
		var button := Button.new()
		button.text = title
		button.focus_mode = Control.FOCUS_NONE
		if not touch:
			button.add_theme_font_size_override("font_size", 11)
			button.custom_minimum_size = Vector2(84, 23)
		controls.add_child(button)
		button.pressed.connect(_training_action.bind(title))
func _training_action(title: String) -> void:
	if finished or not combat_started: return
	var p: Dictionary = local_battle.players[0]
	if title == "-30 HP": p.energy = maxf(0,p.energy-30)
	elif title == "Testar anulação": local_battle.simulate_overworld_mugic()
	elif title == "Dummy": _configure_training_dummy()
	elif title == "Restaurar":
		p.energy=p.max_energy
		p.mugic=BattleHud.MUGICS.initial_count(p.creature)
		p.mugic_spent=[false,false,false]
		local_battle.players[1].energy=local_battle.players[1].max_energy
	else: get_tree().reload_current_scene()


func _show_orb(cards: Array) -> void:
	if is_instance_valid(orb_layer): orb_layer.queue_free()
	orb_layer = CanvasLayer.new()
	orb_layer.layer = 40
	orb_layer.visible = orb_seconds <= 10.0
	add_child(orb_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.02,0.03,0.07,0.65)
	shade.size = Vector2(960,540)
	orb_layer.add_child(shade)
	var panel := Panel.new()
	panel.position = Vector2(170,85)
	panel.size = Vector2(620,370)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101c30")
	style.border_color = Color("e4c17a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel",style)
	shade.add_child(panel)
	_prep_card(panel,"res://ui/menus/deck_cards/squeeze_play.png" if orb_squeeze else "res://battlegears/orb_of_foresight.png",Rect2(15,10,60,60))
	_prep_label(panel,"SQUEEZE PLAY" if orb_squeeze else "ORB OF FORESIGHT",Rect2(80,12,460,38),26,Color("e4c17a"))
	orb_timer = _prep_label(panel,"10s",Rect2(545,12,65,38),20)
	orb_buttons.clear()
	orb_selected = -1
	if cards.is_empty():
		_prep_label(panel,"Aguardando escolha do adversário...",Rect2(10,140,600,80),24)
		return
	_prep_label(panel,"Escolha o próximo ataque. O outro irá para o fundo." if orb_squeeze else "Escolha 1 carta para o topo. As outras 2 irão para o fundo.",Rect2(10,55,600,30),16)
	for i in range(cards.size()):
		var card := int(cards[i])
		var b := Button.new()
		b.position = Vector2(65+i*170,95)
		b.size = Vector2(150,210)
		b.toggle_mode = true
		panel.add_child(b)
		_prep_card(b,"res://ui/menus/deck_cards/" + str(ORB_ATTACK_DB.CARDS[card].asset_key) + ".png",Rect2(5,5,140,200))
		b.pressed.connect(_select_orb.bind(i))
		orb_buttons.append(b)
	orb_confirm = Button.new()
	orb_confirm.text = "ESCOLHER"
	orb_confirm.position = Vector2(210,315)
	orb_confirm.size = Vector2(200,42)
	orb_confirm.disabled = true
	panel.add_child(orb_confirm)
	orb_confirm.pressed.connect(_confirm_orb)

func _select_orb(index: int) -> void:
	orb_selected = index
	for i in range(orb_buttons.size()):
		orb_buttons[i].set_pressed_no_signal(i == index)
		orb_buttons[i].modulate = Color(1.2,1.1,0.65) if i == index else Color.WHITE
	orb_confirm.disabled = false

func _confirm_orb() -> void:
	if orb_selected < 0: return
	orb_confirm.disabled = true
	for b in orb_buttons: b.disabled = true
	_send({"type":"orb_choose","index":orb_selected})

# Network presentation only. Energy, effects and collisions remain server-authoritative.
func _network_pause(card: int) -> float:
	return float({-1:0.15,45:0.20,10:0.20,51:0.40,5:1.75}.get(card,0.25))

func _network_snapshot(msg: Dictionary) -> void:
	if not msg.has("server_time") or fighters.size() != 2: return
	var stamp := float(msg.server_time)
	if not net_samples.is_empty() and stamp <= float(net_samples.back().t): return
	var delay := clampf(0.085 + ping_jitter * 0.002, 0.085, 0.18)
	if net_samples.is_empty(): net_clock = stamp - delay
	var other: Dictionary = msg.players[1-you]
	net_samples.append({"t":stamp,"pos":Vector2(other.x,other.y)})
	while net_samples.size() > 32: net_samples.pop_front()
	var p: Dictionary = msg.players[you]
	net_local = p
	net_cast = float(p.get("cast_left",0))
	net_recoil = float(p.get("recoil_left",0))
	net_dash = float(p.get("dash_left",0))
	var ack := int(p.get("ack",0))
	while not net_pending.is_empty() and int(net_pending[0].seq) <= ack: net_pending.pop_front()
	var expected := Vector2(p.x,p.y)
	if net_cast <= 0 and net_recoil <= 0 and net_dash <= 0 and not bool(p.get("immobile",false)):
		for command in net_pending:
			var v: Vector2 = command.v
			expected = _network_move(expected, v * (260.0 if command.run else 140.0) * float(command.dt) * float(p.get("movement_multiplier",1.0)))
	net_correction = expected - fighters[you].position
	if net_correction.length() > 100.0 or not combat_started:
		fighters[you].position = expected
		net_correction = Vector2.ZERO

func _network_clamp(pos: Vector2) -> Vector2:
	return Vector2(clampf(pos.x,24,1310),clampf(pos.y,30,734))

func _network_move(pos: Vector2, motion: Vector2) -> Vector2:
	var obstacle: Vector2 = targets[1-you]
	var steps := maxi(1,ceili(motion.length()/4.0))
	for i in steps:
		var candidate: Vector2 = EXPLORE.step(pos, motion/float(steps)) if location_active else _network_clamp(pos + motion/float(steps))
		if candidate.distance_to(obstacle) < 48.0 and candidate.distance_to(obstacle) < pos.distance_to(obstacle): break
		pos = candidate
	return pos

func _network_motion(delta: float) -> void:
	if net_local.is_empty(): return
	var delay := clampf(0.085 + ping_jitter * 0.002, 0.085, 0.18)
	var latest := float(net_samples.back().t)
	net_clock = minf(latest, net_clock + delta * clampf(1.0 + (latest-delay-net_clock)*4.0,0.85,1.15))
	while net_samples.size() > 2 and float(net_samples[1].t) <= net_clock: net_samples.pop_front()
	var remote: CombatCreature = fighters[1-you]
	var a: Dictionary = net_samples[0]
	var b: Dictionary = net_samples[1] if net_samples.size()>1 else a
	var weight := clampf((net_clock-float(a.t))/maxf(0.001,float(b.t)-float(a.t)),0,1)
	var start: Vector2 = a.pos
	var destination: Vector2 = b.pos
	remote.position = start.lerp(destination,weight)
	while not net_events.is_empty() and float(net_events[0].server_time) <= net_clock:
		_effect(net_events.pop_front())
	var local: CombatCreature = fighters[you]
	var v := Input.get_vector("move_left","move_right","move_up","move_down")
	var motion := v * (260.0 if Input.is_action_pressed("run") else 140.0) * float(net_local.get("movement_multiplier",1.0))
	if net_dash > 0: motion = Vector2(net_local.get("dash_x",0),net_local.get("dash_y",0))*CombatCreature.DASH_SPEED
	if net_cast > 0: motion = Vector2.ZERO
	if net_recoil > 0: motion = Vector2(net_local.get("recoil_x",0),net_local.get("recoil_y",0))
	if bool(net_local.get("immobile",false)) or float(net_local.get("movement_multiplier",1.0)) <= 0.0: motion = Vector2.ZERO
	if float(net_local.get("knockback_left",0.0)) > 0.0:
		motion = Vector2(net_local.get("knockback_x",0.0),net_local.get("knockback_y",0.0))
		net_local["knockback_left"] = maxf(0.0,float(net_local.get("knockback_left",0.0))-delta)
	var correction := net_correction * (1.0-exp(-12.0*delta))
	net_correction -= correction
	local.position = _network_move(local.position,motion*delta)
	local.position = _network_move(local.position, correction)
	local.velocity = motion
	if v.length() > 0.1 and net_cast <= 0 and net_dash <= 0 and net_recoil <= 0:
		local.facing = v.normalized()
		local._face_left = v.x < 0
	net_cast = maxf(0,net_cast-delta)
	net_dash = maxf(0,net_dash-delta)
	net_recoil = maxf(0,net_recoil-delta)

func _configure_training_dummy() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Configurar Dummy"
	var fields := VBoxContainer.new()
	dialog.add_child(fields)
	var target: Dictionary = local_battle.players[1]
	var inputs: Dictionary = {}
	for key in ["courage","power","wisdom","speed","energy"]:
		var line := HBoxContainer.new()
		fields.add_child(line)
		var label := Label.new()
		label.text = key.capitalize()
		label.custom_minimum_size.x = 100
		line.add_child(label)
		var value := SpinBox.new()
		value.max_value = 10000 if key == "energy" else 1000
		value.min_value = 1 if key == "energy" else 0
		value.value = target.max_energy if key == "energy" else target.disciplines.get(key,0)
		line.add_child(value)
		inputs[key] = value
	var toggles: Dictionary = {}
	for element in ["fire","air","earth","water"]:
		var toggle := CheckBox.new()
		toggle.text = element.capitalize()
		toggle.button_pressed = element in target.elements
		fields.add_child(toggle)
		toggles[element] = toggle
	add_child(dialog)
	dialog.confirmed.connect(func():
		var values: Dictionary = {}
		var elements: Array = []
		for key in inputs: values[key] = inputs[key].value
		for element in toggles:
			if toggles[element].button_pressed: elements.append(element)
		local_battle.configure_dummy(values,elements,values.energy)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(320,400))

func debug_console_available() -> bool:
	return training and not finished and combat_started and not orb_block and is_instance_valid(hud) and local_battle != null and not local_battle.orb_pending

func debug_console_opened() -> void:
	pending_attacks.clear()
	pending_jump = false
	hud.cancel_aim()
	local_battle.players[0].dx = 0.0
	local_battle.players[0].dy = 0.0

var _debug_rock_v2_slots: Dictionary = {}

func debug_console_slot(slot: int, card: int, rock_v2: bool = false) -> bool:
	if not debug_console_available(): return false
	if not local_battle.debug_set_slot(slot, card): return false
	if rock_v2 and card == 1:
		_debug_rock_v2_slots[slot] = true
	else:
		_debug_rock_v2_slots.erase(slot)
	hud._cd_left[slot] = 0.0
	hud.cooldown_for_card(slot, int(hud.attack_hand[slot]))
	return true
