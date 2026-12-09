class_name NeveCaindo
extends Node2D
## Neve caindo (Planícies Glaciais). Os flocos existem só dentro da vista da
## câmera: quando a câmera anda, o floco que sai por um lado volta pelo outro.
## Assim a neve cai sempre em volta do personagem e nada roda fora da tela.

const POR_AREA := 1.0 / 1500.0     # flocos por pixel² da vista
const MAXIMO := 420

var perim
var _flocos: Array[Vector3] = []   # x, y (no mundo) e tamanho/velocidade (z)
var _fase: Array[float] = []
var _vista := Rect2()
var _tempo := 0.0


func _ready() -> void:
	z_index = 49          # por cima do mapa e do personagem, embaixo das nuvens


func _process(dt: float) -> void:
	_tempo += dt
	var v: Rect2 = perim.vista().grow(24)
	_vista = v
	var quer := mini(MAXIMO, int(v.get_area() * POR_AREA))
	while _flocos.size() < quer:
		var z := randf_range(0.6, 1.6)
		_flocos.append(Vector3(v.position.x + randf() * v.size.x, v.position.y + randf() * v.size.y, z))
		_fase.append(randf() * TAU)
	if _flocos.size() > quer:
		_flocos.resize(quer)
		_fase.resize(quer)
	for i in _flocos.size():
		var f := _flocos[i]
		f.y += (22.0 + 26.0 * f.z) * dt
		f.x += (sin(_tempo * 1.3 + _fase[i]) * 10.0 - 6.0) * dt
		# volta pelo outro lado da vista (a neve acompanha a câmera)
		f.x = v.position.x + fposmod(f.x - v.position.x, v.size.x)
		f.y = v.position.y + fposmod(f.y - v.position.y, v.size.y)
		_flocos[i] = f
	queue_redraw()


func _draw() -> void:
	for f in _flocos:
		var t := 2.0 + floorf(f.z * 1.6)
		draw_rect(Rect2(f.x, f.y, t, t), Color(1, 1, 1, 0.55 + 0.25 * (f.z - 0.6)))
