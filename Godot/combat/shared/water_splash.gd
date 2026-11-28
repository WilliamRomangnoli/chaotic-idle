class_name WaterSplash
extends Sprite2D
## Efeito de água da habilidade 1 do Blugon: sobe, chega no pico e baixa.
## Use: var fx := WaterSplash.new(); fx.position = ...; add_child(fx). Some sozinho no fim.

const SHEET_PATH := "res://combat/shared/water_splash_sheet.png"  # 4 frames de 280x200 em uma linha
const SEQUENCE: Array[int] = [3, 2, 1, 0, 1, 2, 3]  # frame menor -> maior -> menor
const FRAME_TIME := 0.08
const SPRITE_SCALE := 0.6
const FEET_Y := 96.0  # do centro da célula até a base da água

var _t := 0.0


func _ready() -> void:
	texture = load(SHEET_PATH)
	if texture == null:
		push_error("Não achei %s. Coloque o arquivo na raiz do projeto (res://)." % SHEET_PATH)
	hframes = 4
	vframes = 1
	scale = Vector2.ONE * SPRITE_SCALE
	offset = Vector2(0.0, -FEET_Y)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame = SEQUENCE[0]


func _process(delta: float) -> void:
	_t += delta
	var i := int(_t / FRAME_TIME)
	if i >= SEQUENCE.size():
		queue_free()
		return
	frame = SEQUENCE[i]
