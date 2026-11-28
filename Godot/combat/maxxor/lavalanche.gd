class_name Lavalanche
extends Node2D
## Habilidade 3 do Maxxor: Lavalanche. Uma bola de lava despenca do céu no ponto à frente
## (com uma marca no chão avisando onde vai cair), explode em lava e deixa um vulcãozinho
## que vai apagando. Causa dano em área na hora da queda.
## Uso: var l := Lavalanche.new(); l.position = ponto_no_chão; add_child(l)

signal hit(target: Node)

const PROJ_SHEET := "res://combat/maxxor/lava_proj_sheet.png"   # 10 frames de 72x48 em uma linha
const IMPACT_SHEET := "res://combat/maxxor/lavalanche_sheet.png" # 4 colunas x 2 linhas de 204x180

const FALL_TIME := 0.45
const RADIUS := 90.0      # raio do dano em área
const DAMAGE := 40.0      # placeholder (chama take_damage(DAMAGE) se o alvo tiver)
const PROJ_SCALE := 1.6
const IMPACT_SCALE := 0.9
const START_OFFSET := Vector2(-120.0, -320.0)  # de onde a bola cai (cima e à esquerda)

var _sprite: Sprite2D
var _t := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = load(PROJ_SHEET)
	if _sprite.texture == null:
		push_error("Não achei %s. Coloque o arquivo na raiz do projeto (res://)." % PROJ_SHEET)
	_sprite.hframes = 10
	_sprite.scale = Vector2.ONE * PROJ_SCALE
	_sprite.position = START_OFFSET
	_sprite.rotation = (Vector2(0.0, -12.0) - START_OFFSET).angle()  # aponta na direção da queda
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / FALL_TIME, 0.0, 1.0)
	_sprite.position = START_OFFSET.lerp(Vector2(0.0, -12.0), k * k)  # acelera ao cair
	_sprite.frame = int(_t * 30.0) % 10
	queue_redraw()
	if k >= 1.0:
		_land()


func _draw() -> void:
	# marca no chão que cresce até a lava cair
	var k := clampf(_t / FALL_TIME, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0 + 70.0 * k, Color(1.0, 0.35, 0.1, 0.18 + 0.2 * k))


func _land() -> void:
	var b := SheetBurst.new()
	b.texture = load(IMPACT_SHEET)
	b.cols = 4
	b.rows = 2
	b.fps = 9.0
	b.anchor = Vector2(0.0, -86.0)  # base da célula (204x180) fica no chão
	var all: Array = []
	for i in 8:
		all.append(i)
	b.frames = all
	b.scale = Vector2.ONE * IMPACT_SCALE
	b.position = position
	get_parent().add_child(b)

	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and (e as Node2D).global_position.distance_to(global_position) < RADIUS:
			hit.emit(e)
			if e.has_method("take_damage"):
				e.call("take_damage", DAMAGE)
	queue_free()
