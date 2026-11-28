extends Node2D
## Cena de teste: chão quadriculado, câmera seguindo o Siado e legenda dos controles.

var siado: Siado
var info: Label
var hud: MaxxorHud


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.16, 0.18, 0.22))

	# a HUD e o jogo escalam juntos em qualquer tamanho de janela (base 960x540)
	var w := get_window()
	w.content_scale_size = Vector2i(960, 540)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

	if _is_frafdo():
		siado = preload("res://creatures/frafdo/frafdo.gd").new()
	else:
		siado = Siado.new()
	siado.position = Vector2(480.0, 300.0)
	add_child(siado)

	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	siado.add_child(cam)
	cam.make_current()

	var layer := CanvasLayer.new()
	add_child(layer)
	info = Label.new()
	info.position = Vector2(10.0, 10.0)
	layer.add_child(info)

	hud = MaxxorHud.new()
	hud.frafdo = _is_frafdo()
	add_child(hud)
	hud.set_energy(siado.energy, siado.max_energy)
	siado.energy_changed.connect(hud.set_energy)
	hud.skill_used.connect(_on_skill_used)

	# dummy de treino à direita do Maxxor (pode criar mais, é só repetir)
	var dummy := Dummy.new()
	dummy.position = siado.position + Vector2(260.0, 0.0)
	add_child(dummy)


func _process(_delta: float) -> void:
	info.text = "WASD/setas: mover | Shift: correr | Espaço: pular | Q: soco | 1: Rock Wave | 2: Shadow Strike | 3: Lavalanche | chegar perto do dummy dá dano\nestado: %s" % siado.get_state()


func _is_frafdo() -> bool:
	return false

func _on_skill_used(index: int) -> void:
	if siado.energy <= 0.0:
		return
	if _is_frafdo() and index < 3:
		siado.cast()
		var fx = preload("res://combat/frafdo/frafdo_skill.gd").new()
		fx.kind = index
		fx.direction = siado.facing
		fx.position = siado.position + siado.facing * 30.0
		add_child(fx)
		return
	# as habilidades não gastam energia
	if index == 0:  # Rock Wave: projétil em linha reta na direção em que ele olha
		siado.cast()
		var wave := RockWave.new()
		wave.direction = siado.facing
		wave.position = siado.position + siado.facing.normalized() * 40.0
		add_child(wave)
	if index == 1:  # Shadow Strike: corte de sombra à frente com explosão em área
		siado.cast()
		var strike := ShadowStrike.new()
		strike.direction = siado.facing
		strike.position = siado.position + siado.facing.normalized() * 30.0
		add_child(strike)
	if index == 2:  # Lavalanche: bola de lava cai à frente e explode em área
		siado.cast()
		var lava := Lavalanche.new()
		lava.position = siado.position + siado.facing.normalized() * 170.0
		add_child(lava)


func _draw() -> void:
	var line_color := Color(1, 1, 1, 0.08)
	for i in range(-40, 41):
		draw_line(Vector2(i * 64.0, -2560.0), Vector2(i * 64.0, 2560.0), line_color)
		draw_line(Vector2(-2560.0, i * 64.0), Vector2(2560.0, i * 64.0), line_color)
