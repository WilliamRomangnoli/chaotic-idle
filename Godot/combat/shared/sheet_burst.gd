class_name SheetBurst
extends Sprite2D
## Toca uma sequência de frames de um sprite sheet e some sozinho no fim.
## Preencha texture, cols, rows, frames, fps e anchor antes do add_child().

var cols := 4
var rows := 5
var frames: Array = []
var fps := 20.0
var anchor := Vector2.ZERO  # deslocamento para a base do efeito ficar no ponto da posição

var _t := 0.0


func _ready() -> void:
	hframes = cols
	vframes = rows
	offset = anchor
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame = frames[0]


func _process(delta: float) -> void:
	_t += delta
	var i := int(_t * fps)
	if i >= frames.size():
		queue_free()
		return
	frame = frames[i]
