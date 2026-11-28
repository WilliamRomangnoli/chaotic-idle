class_name ShadowStrike
extends Node2D
## Habilidade 2 do Maxxor: Shadow Strike. Um corte de sombra dispara rápido à frente
## e, ao chegar no ponto, as garras de sombra explodem do chão causando dano em área.
## Uso: var s := ShadowStrike.new(); s.position = pé_do_personagem; s.direction = facing; add_child(s)

signal hit(target: Node)

const PROJ_SHEET := "res://combat/maxxor/shadow_proj_sheet.png"      # 10 frames de 72x48 em uma linha
const IMPACT_SHEET := "res://combat/maxxor/shadow_strike_sheet.png"  # 4 colunas x 5 linhas de 212x170

const DISTANCE := 150.0   # até onde o corte vai antes de explodir
const SPEED := 900.0
const RADIUS := 80.0      # raio do dano em área
const DAMAGE := 30.0      # placeholder (chama take_damage(DAMAGE) se o alvo tiver)
const PROJ_SCALE := 1.3
const IMPACT_SCALE := 0.8
const SLASH_HEIGHT := 24.0

var direction := Vector2.DOWN

var _sprite: Sprite2D
var _target := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	direction = direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN
	_target = position + direction * DISTANCE
	_sprite = Sprite2D.new()
	_sprite.texture = load(PROJ_SHEET)
	if _sprite.texture == null:
		push_error("Não achei %s. Coloque o arquivo na raiz do projeto (res://)." % PROJ_SHEET)
	_sprite.hframes = 10
	_sprite.scale = Vector2.ONE * PROJ_SCALE
	_sprite.position = Vector2(0.0, -SLASH_HEIGHT)
	_sprite.rotation = direction.angle()
	_sprite.flip_v = direction.x < 0.0
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)


func _process(delta: float) -> void:
	_t += delta
	_sprite.frame = int(_t * 30.0) % 10
	position = position.move_toward(_target, SPEED * delta)
	if position.is_equal_approx(_target):
		_erupt()


func _erupt() -> void:
	var b := SheetBurst.new()
	b.texture = load(IMPACT_SHEET)
	b.cols = 4
	b.rows = 5
	b.fps = 22.0
	b.anchor = Vector2(0.0, -81.0)  # base da célula (212x170) fica no chão
	var all: Array = []
	for i in 20:
		all.append(i)
	b.frames = all
	b.scale = Vector2.ONE * IMPACT_SCALE
	b.position = _target
	get_parent().add_child(b)

	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and (e as Node2D).global_position.distance_to(_target) < RADIUS:
			hit.emit(e)
			if e.has_method("take_damage"):
				e.call("take_damage", DAMAGE)
	queue_free()
