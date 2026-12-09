class_name ExplorePecas
## Peças desenhadas dos mapas exportados (Caverna de Cristal, Lagoa de Lava,
## Túnel da Tempestade): cada uma é um pedaço de uma imagem, posto na frente
## de quem está acima dos seus pés. Ficam translúcidas quando cobrem o
## personagem (PerimGame._drawCrystalCaveScenery).

## Brilhos que passam pelas faces dos cristais (CrystalCaveReflections),
## em coordenadas de 200 x 250 dentro do desenho.
const FACETAS := {
	"quartz": [
		[[Vector2(103, 6), Vector2(57, 64), Vector2(73, 87), Vector2(101, 62)], Vector2(80, 51)],
		[[Vector2(104, 69), Vector2(120, 95), Vector2(109, 160), Vector2(92, 177), Vector2(87, 151)], Vector2(105, 123)],
	],
	"tallQuartz": [
		[[Vector2(108, 6), Vector2(64, 63), Vector2(98, 78), Vector2(112, 44)], Vector2(93, 50)],
		[[Vector2(106, 77), Vector2(121, 68), Vector2(112, 115), Vector2(101, 166), Vector2(98, 98)], Vector2(109, 112)],
	],
	"ring": [
		[[Vector2(81, 4), Vector2(57, 18), Vector2(46, 31), Vector2(61, 45), Vector2(75, 28)], Vector2(61, 22)],
		[[Vector2(180, 43), Vector2(159, 54), Vector2(145, 75), Vector2(157, 72)], Vector2(161, 57)],
		[[Vector2(185, 104), Vector2(160, 112), Vector2(147, 130), Vector2(169, 120)], Vector2(168, 113)],
		[[Vector2(98, 198), Vector2(85, 207), Vector2(73, 231), Vector2(86, 219)], Vector2(85, 213)],
	],
	"stonePillar": [
		[[Vector2(157, 22), Vector2(134, 38), Vector2(125, 57), Vector2(140, 48)], Vector2(139, 39)],
		[[Vector2(153, 144), Vector2(131, 150), Vector2(122, 170), Vector2(142, 160)], Vector2(137, 155)],
		[[Vector2(66, 210), Vector2(48, 222), Vector2(38, 240), Vector2(52, 231)], Vector2(51, 224)],
	],
	"encrustedPillar": [
		[[Vector2(160, 31), Vector2(127, 48), Vector2(115, 56), Vector2(139, 48)], Vector2(137, 46)],
		[[Vector2(153, 131), Vector2(130, 139), Vector2(117, 155), Vector2(139, 148)], Vector2(132, 143)],
		[[Vector2(172, 212), Vector2(153, 220), Vector2(145, 237), Vector2(160, 232)], Vector2(156, 224)],
	],
}


## A abertura do anel de cristal (CrystalCaveWorld._ringOpening).
static func abertura_do_anel(anel: Dictionary) -> Rect2:
	var a: Array = anel.arte
	var centro := Vector2(a[0] + a[2] * 0.476, a[1] + a[3] * 0.474)
	var tamanho := Vector2(a[2] * 0.40, a[3] * 0.38)
	return Rect2(centro - tamanho / 2, tamanho)


static func dentro_do_anel(anel: Dictionary, corpo: Rect2) -> bool:
	var abertura := abertura_do_anel(anel)
	var raio := abertura.size / 2
	var centro := abertura.get_center()
	var dx := maxf(absf(corpo.position.x - centro.x), absf(corpo.end.x - centro.x)) / raio.x
	var dy := maxf(absf(corpo.position.y - centro.y), absf(corpo.end.y - centro.y)) / raio.y
	return dx * dx + dy * dy <= 1


## Voando, só se passa pelo plano do anel pela abertura (canCrossRing).
static func pode_cruzar_o_anel(anel: Dictionary, de: Vector2, para: Vector2, altitude: float, corpo: float) -> bool:
	var a: Array = anel.arte
	var y: float = anel.centro_y
	var metade := corpo * 0.3
	var plano := Rect2(a[0], y - 8, a[2], 16)
	var chega := minf(de.y, para.y) <= plano.end.y and maxf(de.y, para.y) >= plano.position.y
	if not chega or para.x + metade <= plano.position.x or para.x - metade >= plano.end.x:
		return true
	var pes_no_plano := y - altitude
	if dentro_do_anel(anel, Rect2(para.x - metade, pes_no_plano - corpo, metade * 2, corpo)):
		return true
	return absf(de.y - y) <= 8 and (de.y - y) * (para.y - y) >= 0 and absf(para.y - y) > absf(de.y - y)


static func criar(d: Dictionary, mapa) -> Peca:
	var p := Peca.new()
	p.textura = mapa.textura(d.textura)
	p.fonte = Rect2(d.fonte[0], d.fonte[1], d.fonte[2], d.fonte[3])
	p.arte = Rect2(d.arte[0], d.arte[1], d.arte[2], d.arte[3])
	p.position = Vector2(p.arte.get_center().x, d.pes)
	p.arte.position -= p.position
	p.flip = d.get("flip", false)
	p.brilho = d.get("brilho", "")
	p.opaca = d.get("opaco", false)
	p.anel = d.get("anel", false)
	return p


class Peca extends Node2D:
	var textura: Texture2D
	var fonte: Rect2
	var arte: Rect2  # relativa à posição (os pés)
	var flip := false
	var brilho := ""
	var opaca := false
	var anel := false
	var perim

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func arte_no_mundo() -> Rect2:
		return Rect2(arte.position + position, arte.size)

	func _draw() -> void:
		if flip:
			draw_set_transform(Vector2.ZERO, 0, Vector2(-1, 1))
			draw_texture_rect_region(textura, Rect2(-arte.end.x, arte.position.y, arte.size.x, arte.size.y), fonte)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect_region(textura, arte, fonte)
		if brilho != "":
			ExplorePecas.desenhar_brilho(self, arte, brilho, perim._tempo, flip)


static func desenhar_brilho(c: CanvasItem, arte: Rect2, tipo: String, tempo: float, flip: bool) -> void:
	var facetas: Array = FACETAS[tipo]
	var semente := (arte.get_center().x) * 0.017 + arte.end.y * 0.028
	var duracao := 4.0 + 1.3 * ((sin(semente) + 1) / 2)
	var origem := Vector2(arte.end.x if flip else arte.position.x, arte.position.y)
	var escala := Vector2((-arte.size.x if flip else arte.size.x) / 200.0, arte.size.y / 250.0)
	for i in facetas.size():
		var t := fposmod(tempo / duracao + semente + i * 0.29, 1.0) / 0.34
		if t >= 1:
			continue
		var pontos: Array = facetas[i][0]
		var faisca: Vector2 = facetas[i][1]
		var caixa := Rect2(pontos[0], Vector2.ZERO)
		for p in pontos:
			caixa = caixa.expand(p)
		var alfa := sin(PI * t)
		var y := caixa.position.y + caixa.size.y * t
		var a := Vector2(caixa.get_center().x - 11, y - 14)
		var b := Vector2(caixa.get_center().x + 11, y + 14)
		var eixo := b - a
		var poligono := PackedVector2Array()
		var cores := PackedColorArray()
		for p in pontos:
			var s := clampf((p - a).dot(eixo) / eixo.length_squared(), 0, 1)
			var forca := 0.0
			if s < 0.39:
				forca = 0.32 * s / 0.39
			elif s < 0.54:
				forca = lerpf(0.32, 0.70, (s - 0.39) / 0.15)
			else:
				forca = 0.70 * (1 - (s - 0.54) / 0.46)
			poligono.append(origem + p * escala)
			cores.append(Color(1, 0.88, 0.94, forca * alfa))
		c.draw_polygon(poligono, cores)
		var brilho := maxf(0.0, 1 - absf(t - 0.52) * 5)
		if brilho > 0 and arte.size.y >= 56:
			var centro := origem + faisca * escala
			var raio := 16 * absf(escala.x)
			for k in 4:
				c.draw_circle(centro, raio * (1 - k * 0.22), Color(1, 0.88, 0.95, 0.54 * brilho * 0.3))
			var cor := Color(1, 0.95, 0.98, 0.86 * brilho)
			c.draw_line(centro - Vector2(0, 7) * absf(escala.y), centro + Vector2(0, 7) * absf(escala.y), cor, 1.25)
			c.draw_line(centro - Vector2(5, 0) * absf(escala.x), centro + Vector2(5, 0) * absf(escala.x), cor, 1.25)


## Luz rosa no chão em volta dos cristais grandes (paintFloor).
class Reflexos extends Node2D:
	var perim
	var lista: Array = []

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t: float = perim._tempo
		var tela: Rect2 = perim.vista()
		for r in lista:
			var pes := Vector2(r[0], r[1])
			var raio: float = r[2]
			if not tela.grow(raio).has_point(pes):
				continue  # fora da tela
			var forca := 0.22 + 0.07 * sin(t * 1.5 + pes.x * 0.03)
			draw_set_transform(pes - Vector2(0, 5), 0, Vector2(1, 0.39))
			for k in 6:
				draw_circle(Vector2.ZERO, raio * (1 - k / 6.0), Color(1, 0.384, 0.616, forca / 6.0))
		draw_set_transform(Vector2.ZERO)


## Pedras do teto, sempre por cima (CrystalCaveWorld.paintRoof).
class Teto extends Node2D:
	var perim
	var pecas: Array = []

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var corpo: Rect2 = perim.corpo_do_jogador()
		for p in pecas:
			var arte: Rect2 = p.arte_no_mundo()
			var cor := Color(1, 1, 1, 0.4) if arte.intersects(corpo) else Color.WHITE
			if p.flip:
				draw_set_transform(Vector2(arte.get_center().x * 2, 0), 0, Vector2(-1, 1))
				draw_texture_rect_region(p.textura, arte, p.fonte, cor)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_texture_rect_region(p.textura, arte, p.fonte, cor)
