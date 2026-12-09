extends Node2D
const FRAMES = [
	preload("res://world/locations/forest_of_life/butterflies/borboleta_1.png"),
	preload("res://world/locations/forest_of_life/butterflies/borboleta_2.png"),
	preload("res://world/locations/forest_of_life/butterflies/borboleta_3.png"),
	preload("res://world/locations/forest_of_life/butterflies/borboleta_4.png"),
	preload("res://world/locations/forest_of_life/butterflies/borboleta_5.png"),
	preload("res://world/locations/forest_of_life/butterflies/borboleta_6.png")
]
const ORDER = [0, 1, 2, 3, 4, 5]
var origin: Vector2
var time := 0.0
var phase := 0.0
var speed := 1.0
var wing: Sprite2D
var height := 24.0
func _ready() -> void:
	origin = position
	phase = fposmod(origin.x * 0.13 + origin.y * 0.17, TAU)
	time = phase
	speed = 0.8 + 0.35 * sin(phase)
	z_index = 4
	wing = Sprite2D.new()
	wing.texture = FRAMES[0]
	wing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wing.scale = Vector2.ONE * (0.30 + 0.04 * cos(phase))
	wing.offset = Vector2(0, -34)
	add_child(wing)
func _process(delta: float) -> void:
	time += delta * speed
	var t := time
	position = origin + Vector2(sin(t * 0.65) * 65.0 + sin(t * 0.23) * 18.0, cos(t * 0.9) * 30.0 + sin(t * 2.1) * 8.0)
	height = 24.0 + sin(t * 1.7) * 7.0
	wing.position.y = -height
	wing.flip_h = cos(t * 0.65) * 42.25 + cos(t * 0.23) * 4.14 < 0.0
	wing.texture = FRAMES[ORDER[posmod(int(t * 18.0), ORDER.size())]]
	queue_redraw()
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 5.0, Color(0.05, 0.08, 0.04, 0.18))
	draw_set_transform(Vector2.ZERO)
