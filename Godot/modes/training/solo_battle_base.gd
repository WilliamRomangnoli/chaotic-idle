extends Node2D
## Cena de teste: chão quadriculado, câmera seguindo o CombatCreature e legenda dos controles.

const TCG = preload("res://combat/rules/damage_calculator.gd")

var fighter: CombatCreature
var info: Label
var hud: BattleHud


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.16, 0.18, 0.22))

	# a HUD e o jogo escalam juntos em qualquer tamanho de janela (base 960x540)
	var w := get_window()
	w.content_scale_size = Vector2i(960, 540)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

	if _is_frafdo():
		fighter = preload("res://creatures/frafdo/frafdo.gd").new()
	else:
		fighter = CombatCreature.new()
	fighter.position = Vector2(480.0, 300.0)
	add_child(fighter)

	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	fighter.add_child(cam)
	cam.make_current()

	var layer := CanvasLayer.new()
	add_child(layer)
	info = Label.new()
	info.position = Vector2(10.0, 10.0)
	layer.add_child(info)

	hud = BattleHud.new()
	hud.frafdo = _is_frafdo()
	add_child(hud)
	hud.set_energy(fighter.energy, fighter.max_energy)
	fighter.energy_changed.connect(hud.set_energy)
	hud.skill_used.connect(_on_skill_used)
	hud.mugic_used.connect(_on_mugic_used)
	hud.passive_used.connect(_on_passive_used)
	hud.configure_aim(fighter)
	fighter.external_attack_input = true

	# dummy de treino à direita do Maxxor (pode criar mais, é só repetir)
	var dummy := Dummy.new()
	dummy.position = fighter.position + Vector2(260.0, 0.0)
	add_child(dummy)


func _process(_delta: float) -> void:
	info.text = "WASD/setas: mover | Shift: correr | Espaço: dash | Q: soco | 1: Rock Wave | 2: Shadow Strike | 3: Lavalanche | chegar perto do dummy dá dano\nestado: %s" % fighter.get_state()


func _is_frafdo() -> bool:
	return false

func _on_passive_used() -> void:
	if not hud.can_passive():
		return
	hud.set_mugic_count(hud.mugic_count - hud.ABILITIES.COST)
	fighter.energy = minf(fighter.max_energy, fighter.energy + hud.ABILITIES.HEAL)
	fighter.energy_changed.emit(fighter.energy, fighter.max_energy)

func _on_mugic_used(index: int) -> void:
	if not hud.consume_local_mugic(index):
		return
	fighter.energy = minf(fighter.max_energy, fighter.energy + float(hud.mugic_card(index).get("amount", 0.0)))
	fighter.energy_changed.emit(fighter.energy, fighter.max_energy)

func _on_skill_used(index: int) -> void:
	if fighter.energy <= 0.0:
		return
	fighter.facing = hud.aim_direction
	fighter._face_left = fighter.facing.x < 0.0
	if index == 3:
		fighter.punch()
		return
	var attacker: Dictionary = TCG.profile("FRAFDO" if _is_frafdo() else "MAXXOR")
	var defender: Dictionary = TCG.profile("MAXXOR" if _is_frafdo() else "FRAFDO")
	defender["disciplines"] = {"courage": 0, "power": 0, "wisdom": 0, "speed": 0}
	defender["discipline_modifiers"] = {}
	defender["adjacent_overworld_allies"] = 0
	var damage: float = TCG.attack_damage(attacker, index, defender)
	if _is_frafdo() and index < 3:
		fighter.cast()
		if index == 2:
			var hit_targets: Dictionary = {}
			for j in range(7):
				var stone = preload("res://combat/effects/legacy_attack_effect.gd").new()
				stone.kind = 2
				stone.damage = damage
				stone.hit_targets = hit_targets
				stone.direction = fighter.facing.rotated(deg_to_rad(-30.0 + j * 10.0))
				stone.position = fighter.position + stone.direction * 30.0
				add_child(stone)
			return
		var fx = preload("res://combat/effects/legacy_attack_effect.gd").new()
		fx.kind = index
		fx.damage = damage
		fx.direction = fighter.facing
		fx.position = fighter.position + fighter.facing * 30.0
		add_child(fx)
		return
	# as habilidades não gastam energia
	if index == 0:  # Rock Wave: projétil em linha reta na direção em que ele olha
		fighter.cast()
		var wave := RockWave.new()
		wave.damage = damage
		wave.direction = fighter.facing
		wave.position = fighter.position + fighter.facing.normalized() * 40.0
		add_child(wave)
	if index == 1:  # Shadow Strike: corte de sombra à frente com explosão em área
		fighter.cast()
		var strike := ShadowStrike.new()
		strike.damage = damage
		strike.direction = fighter.facing
		strike.position = fighter.position + fighter.facing.normalized() * 30.0
		add_child(strike)
	if index == 2:  # Lavalanche: rajada direcional
		fighter.cast()
		var lava := Lavalanche.new()
		lava.damage = damage
		lava.position = fighter.position
		lava.heading = fighter.facing.normalized()
		lava.caster = fighter
		lava.local_damage = true
		add_child(lava)


func _draw() -> void:
	var line_color := Color(1, 1, 1, 0.08)
	for i in range(-40, 41):
		draw_line(Vector2(i * 64.0, -2560.0), Vector2(i * 64.0, 2560.0), line_color)
		draw_line(Vector2(-2560.0, i * 64.0), Vector2(2560.0, i * 64.0), line_color)
