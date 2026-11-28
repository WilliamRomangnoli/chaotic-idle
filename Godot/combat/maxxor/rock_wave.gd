class_name RockWave
extends Node2D
## Habilidade 1 do Maxxor: Rock Wave. Uma pedra sai em linha reta na direção em que o
## personagem olha, deixando pequenas rachaduras no chão, e explode em uma onda de pedras
## ao chegar no fim do alcance (ou ao encostar em algo do grupo "enemies").
## Uso: var w := RockWave.new(); w.position = pé_do_personagem; w.direction = facing; add_child(w)

signal hit(target: Node)

const PROJ_SHEET := "res://combat/maxxor/rock_proj_sheet.png"   # 10 frames de 84x48 em uma linha
const IMPACT_SHEET := "res://combat/maxxor/rock_wave_sheet.png" # 4 colunas x 5 linhas de 212x204

const SPEED := 520.0        # pixels por segundo
const RANGE := 480.0        # alcance antes de explodir
const TRAIL_EVERY := 44.0   # distância entre as rachaduras deixadas no chão
const HIT_RADIUS := 40.0
const DAMAGE := 20.0        # placeholder (chama take_damage(DAMAGE) se o alvo tiver)
const PROJ_SCALE := 1.4
const IMPACT_SCALE := 0.7
const ROCK_HEIGHT := 20.0   # altura da pedra em relação ao chão

var direction := Vector2.RIGHT

var _sprite: Sprite2D
var _traveled := 0.0
var _next_trail := 0.0
var _t := 0.0


func _ready() -> void:
	direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	_sprite = Sprite2D.new()
	_sprite.texture = load(PROJ_SHEET)
	if _sprite.texture == null:
		push_error("Não achei %s. Coloque o arquivo na raiz do projeto (res://)." % PROJ_SHEET)
	_sprite.hframes = 10
	_sprite.scale = Vector2.ONE * PROJ_SCALE
	_sprite.position = Vector2(0.0, -ROCK_HEIGHT)
	_sprite.rotation = direction.angle()
	_sprite.flip_v = direction.x < 0.0  # mantém a pedra "em pé" quando vai para a esquerda
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_spawn_burst(position, [0, 1, 2, 3, 4, 5, 6, 7], 24.0, 0.8)  # rachadura onde sai


func _process(delta: float) -> void:
	_t += delta
	_sprite.frame = int(_t * 20.0) % 10

	var step := SPEED * delta
	position += direction * step
	_traveled += step

	while _traveled >= _next_trail:
		_next_trail += TRAIL_EVERY
		_spawn_burst(position, [0, 1, 2, 3, 4, 5, 6, 7], 26.0, 0.55)

	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and (e as Node2D).global_position.distance_to(global_position) < HIT_RADIUS:
			hit.emit(e)
			if e.has_method("take_damage"):
				e.call("take_damage", DAMAGE)
			_explode()
			return

	if _traveled >= RANGE:
		_explode()


func _explode() -> void:
	var all: Array = []
	for i in 20:
		all.append(i)
	_spawn_burst(position, all, 20.0, IMPACT_SCALE)
	queue_free()


func _spawn_burst(pos: Vector2, frames: Array, fps: float, burst_scale: float) -> void:
	var b := Burst.new()
	b.texture = load(IMPACT_SHEET)
	b.frames = frames
	b.fps = fps
	b.scale = Vector2.ONE * burst_scale
	b.position = pos
	get_parent().add_child(b)


## Animação curta do sheet de impacto; some sozinha no fim.
class Burst extends Sprite2D:
	var frames: Array = []
	var fps := 20.0
	var _t := 0.0

	func _ready() -> void:
		hframes = 4
		vframes = 5
		offset = Vector2(0.0, -98.0)  # base da célula (212x204) fica no chão
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame = frames[0]

	func _process(delta: float) -> void:
		_t += delta
		var i := int(_t * fps)
		if i >= frames.size():
			queue_free()
			return
		frame = frames[i]
