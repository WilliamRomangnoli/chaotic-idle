class_name SombraDasNuvens
extends Node2D
## Sombra de nuvens passando por cima do mapa (Floresta da Vida).
## Um retângulo do tamanho da tela, sempre em cima da vista da câmera; o
## desenho das nuvens é feito na placa de vídeo (shaders/sombra_das_nuvens).
## Fica por cima das peças e do personagem (as nuvens fazem sombra em tudo).

const SHADER := preload("res://modes/exploration/world_life/sombra_das_nuvens.gdshader")
const NUVENS := preload("res://modes/exploration/world_life/nuvens.png")

var perim
var _tamanho := Vector2.ZERO


func _ready() -> void:
	z_index = 50
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("nuvens", NUVENS)
	material = m


func _process(_dt: float) -> void:
	var v: Rect2 = perim.vista().grow(32)
	position = v.position
	if v.size != _tamanho:
		_tamanho = v.size
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, _tamanho), Color.WHITE)
