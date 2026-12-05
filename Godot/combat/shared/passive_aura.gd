extends Sprite2D

const SHEET = preload("res://combat/shared/passive_aura.png")
const FPS := 12.0
var elapsed := 0.0

func _ready() -> void:
	texture = SHEET
	hframes = 6
	vframes = 2
	frame = 0
	z_index = 5
	var cell := Vector2(SHEET.get_width() / 6.0, SHEET.get_height() / 2.0)
	scale = Vector2(140.0, 125.0) / cell
	position = Vector2(0.0, -57.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	elapsed += delta
	var next_frame := int(elapsed * FPS)
	if next_frame >= 12:
		queue_free()
		return
	frame = next_frame
