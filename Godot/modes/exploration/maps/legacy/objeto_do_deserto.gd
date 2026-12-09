class_name ExploreObjetoDoDeserto
## Um objeto do deserto (pedra, palmeira, cacto, ruína...), como DesertProp
## em lib/perim/mipedian_world.dart. O tipo é a casa do atlas
## perim_mipedian.webp (4 x 4).

var id: String
var tipo: int
var pes: Vector2
var largura: float
## Nos mapas exportados do Flutter: o retângulo da arte e da base já vêm
## prontos, junto com a imagem (textura) e o pedaço dela (fonte).
var arte_pronta := Rect2()
var base_pronta := Rect2()
var fonte := Rect2()
var textura: Texture2D
## "arvore", "objeto", "acampamento", "fogueira", "caverna"...
var especie := ""
## Vale do Medo: arte espelhada e sombra no chão.
var virado := false
var sombra := false
## Peça pequena (mato, pedrinha): some na vista de longe do vale, para não travar.
var miudo := false
## Vale do Medo: raiz deitada no chão (quem voa passa por cima dela).
var rasteiro := false
## Quanto mais para baixo a peça conta na hora de decidir quem fica na frente
## (as peças em cima do planalto ficam na frente do paredão).
var ordem := 0.0
var _solido = null
var _cobertura = null


func _init(i: String, t: int, p: Vector2, w: float) -> void:
	id = i
	tipo = t
	pes = p
	largura = w


## Onde a imagem é desenhada.
func arte() -> Rect2:
	if arte_pronta.has_area():
		return arte_pronta
	return Rect2(pes.x - largura / 2.0, pes.y - largura * 0.94, largura, largura)


## Arbustos e capim escondem o jogador.
func cobertura() -> bool:
	if _cobertura != null:
		return _cobertura
	return tipo == 8 or tipo == 14


func solido() -> bool:
	if _solido != null:
		return _solido
	return tipo in [4, 5, 6, 7, 9, 10, 11, 13, 15]


func base() -> Rect2:
	if base_pronta.has_area():
		return base_pronta
	var w := largura * 0.40
	match tipo:
		6: w = largura * 0.13
		7: w = largura * 0.38
		4: w = largura * 0.42
		5: w = largura * 0.7
		9: w = largura * 0.22
		10: w = largura * 0.40
		13: w = largura * 0.66
	var h := maxf(7, w * 0.40)
	var centro := pes - Vector2(0, largura * 0.035)
	return Rect2(centro - Vector2(w, h) / 2.0, Vector2(w, h))


## A pegada do jogador bate neste objeto? (DesertProp.blocks.)
func bloqueia(corpo: Rect2) -> bool:
	if tipo == 11:
		for lado in [-0.32, 0.32]:
			var c: Vector2 = pes + Vector2(largura * lado, -largura * 0.035)
			var tam := Vector2(largura * 0.17, largura * 0.13)
			if Rect2(c - tam / 2.0, tam).intersects(corpo):
				return true
		return false
	var b := base()
	if not solido() or not b.intersects(corpo):
		return false
	var c := b.get_center()
	var dx := (clampf(c.x, corpo.position.x, corpo.end.x) - c.x) / (b.size.x / 2.0)
	var dy := (clampf(c.y, corpo.position.y, corpo.end.y) - c.y) / (b.size.y / 2.0)
	return dx * dx + dy * dy < 1
