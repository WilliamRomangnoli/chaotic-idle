class_name ExploreBorboleta
extends Node2D
## ExploreBorboleta da Floresta da Vida: um bichinho (NPC) que voa pela floresta.
## - Voa de um ponto a outro perto de "casa", em curvas, subindo e descendo.
## - Às vezes pousa (numa flor) e fica batendo as asas devagar.
## - Se o personagem chega perto, foge voando rápido e alto.
## As asas batem trocando as 6 poses desenhadas (assets/floresta_da_vida).
## Fora da tela ela fica parada: não gasta nada (regra do projeto).

const QUADROS := [
	preload("res://modes/exploration/maps/data/butterflies/borboleta_1.png"),
	preload("res://modes/exploration/maps/data/butterflies/borboleta_6.png"),
	preload("res://modes/exploration/maps/data/butterflies/borboleta_5.png"),
	preload("res://modes/exploration/maps/data/butterflies/borboleta_2.png"),
	preload("res://modes/exploration/maps/data/butterflies/borboleta_4.png"),
	preload("res://modes/exploration/maps/data/butterflies/borboleta_3.png"),
]
## A ordem das poses numa batida de asas (abre, fecha, abre).
const BATIDA := [0, 1, 2, 3, 4, 5, 3, 2, 1]
const ESCALA := 0.38
const RAIO_DE_CASA := 320.0
const DISTANCIA_DE_SUSTO := 80.0

## O personagem (para fugir dele). Pode ficar vazio.
var jogador: Node2D
## Diz se um ponto do chão é bom para pousar (o mapa decide). Pode ficar vazio.
var pode_pousar: Callable

var casa := Vector2.ZERO
var _alvo := Vector2.ZERO
var _vel := Vector2.ZERO
var _altura := 26.0
var _altura_alvo := 26.0
var _pousada := 0.0          # segundos que ainda fica pousada
var _fugindo := 0.0          # segundos que ainda foge
var _tempo := 0.0
var _rnd := RandomNumberGenerator.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rnd.randomize()
	_tempo = _rnd.randf() * 10.0
	if casa == Vector2.ZERO:
		casa = position
	_novo_alvo()
	# fora da tela: não roda nada
	var olho := VisibleOnScreenNotifier2D.new()
	olho.rect = Rect2(-60, -120, 120, 140)
	olho.screen_entered.connect(func(): set_process(true))
	olho.screen_exited.connect(func(): set_process(false))
	add_child(olho)
	set_process(false)


func _novo_alvo() -> void:
	var a := _rnd.randf() * TAU
	_alvo = casa + Vector2(cos(a), sin(a) * 0.7) * _rnd.randf_range(60.0, RAIO_DE_CASA)
	_altura_alvo = _rnd.randf_range(18.0, 40.0)


func _process(dt: float) -> void:
	_tempo += dt
	# susto: o personagem chegou perto
	if jogador != null and _fugindo <= 0.0 and jogador.position.distance_to(position) < DISTANCIA_DE_SUSTO:
		var fuga := (position - jogador.position).normalized()
		if fuga == Vector2.ZERO:
			fuga = Vector2.UP
		_alvo = position + fuga.rotated(_rnd.randf_range(-0.6, 0.6)) * _rnd.randf_range(220.0, 320.0)
		casa = _alvo
		_fugindo = 1.6
		_pousada = 0.0
		_altura_alvo = 70.0
	_fugindo -= dt

	if _pousada > 0.0:
		_pousada -= dt
		_altura = move_toward(_altura, 0.0, 60.0 * dt)
		_vel = Vector2.ZERO
		if _pousada <= 0.0:
			_novo_alvo()
	else:
		var rapida := _fugindo > 0.0
		var quer := (_alvo - position)
		var velocidade := 150.0 if rapida else 45.0
		# voo em curvas: a direção balança dos lados
		var dir := quer.normalized().rotated(sin(_tempo * 3.1) * 0.7)
		_vel = _vel.lerp(dir * velocidade, clampf(dt * 3.0, 0.0, 1.0))
		position += _vel * dt
		_altura = lerpf(_altura, _altura_alvo, clampf(dt * 2.0, 0.0, 1.0))
		if quer.length() < 14.0:
			if not rapida and _rnd.randf() < 0.45 and (not pode_pousar.is_valid() or pode_pousar.call(position)):
				_pousada = _rnd.randf_range(1.5, 4.0)
			else:
				_novo_alvo()
	queue_redraw()


func _draw() -> void:
	var no_chao := _altura < 2.0
	# sombra no chão (menor quanto mais alto)
	var s := clampf(1.0 - _altura / 120.0, 0.45, 1.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 7.0 * s, Color(0, 0, 0, 0.28 * s))
	draw_set_transform(Vector2.ZERO)
	# asas: rápido voando, devagar pousada
	var fps := 4.0 if no_chao else (22.0 if _fugindo > 0.0 else 14.0)
	var q: Texture2D = QUADROS[BATIDA[int(_tempo * fps) % BATIDA.size()]]
	var balanco := 0.0 if no_chao else sin(_tempo * 6.0) * 3.0
	var tam := q.get_size() * ESCALA
	var espelho := -1.0 if _vel.x < -2.0 else 1.0
	draw_set_transform(Vector2(0, -_altura - balanco - tam.y * 0.5), 0, Vector2(espelho, 1))
	draw_texture_rect(q, Rect2(-tam * 0.5, tam), false)
	draw_set_transform(Vector2.ZERO)
