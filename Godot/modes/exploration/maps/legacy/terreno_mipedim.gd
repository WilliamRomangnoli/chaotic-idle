class_name ExploreTerrenoMipedim
extends Node2D
## O chão de um pedaço (512 x 512) do Oásis Mipedim, como PerimGame._terrain:
## areia do atlas, cristas de vento, dunas, margem, grama, água, vaus e as
## pedras da travessia.
##
## Como no Flutter, cada pedaço é desenhado uma vez numa imagem (aqui, um
## SubViewport) e depois só essa imagem aparece na tela.

const ATLAS := preload("res://modes/exploration/maps/data/images/perim_mipedian.webp")
const REGIAO_DO_OASIS := Rect2(2300, 1950, 2800, 1800)

static var _areia: Texture2D
static var _agua: Texture2D
static var _grama: Texture2D

var cx := 0
var cy := 0


## Casa n do atlas 4 x 4, com a mesma margem do Flutter (PerimGame.source).
static func fonte(n: int) -> Rect2:
	var celula: float = min(ATLAS.get_width(), ATLAS.get_height()) / 4.0
	return Rect2(floor(n % 4 * celula) + 4.0, floor(n / 4 * celula) + 4.0,
		floor(celula) - 8.0, floor(celula) - 8.0)


static func _preparar_texturas() -> void:
	if _areia != null:
		return
	var atlas := ATLAS.get_image()
	atlas.decompress()
	var areia := atlas.get_region(Rect2i(fonte(0)))
	_areia = ImageTexture.create_from_image(areia)
	_agua = ImageTexture.create_from_image(atlas.get_region(Rect2i(fonte(3))))
	# Grama: a areia reduzida para 64 px e tingida de verde (PerimGame.onLoad).
	var grama: Image = areia.duplicate()
	grama.resize(64, 64, Image.INTERPOLATE_NEAREST)
	var tinta := Color("66aa88")
	for y in 64:
		for x in 64:
			var c := grama.get_pixel(x, y)
			grama.set_pixel(x, y, Color(c.r * tinta.r, c.g * tinta.g, c.b * tinta.b, 1))
	_grama = ImageTexture.create_from_image(grama)


## Cria o nó que mostra este pedaço. O desenho acontece no próximo quadro.
static func criar(x: int, y: int) -> Sprite2D:
	_preparar_texturas()
	var visor := SubViewport.new()
	visor.size = Vector2i(512, 512)
	visor.transparent_bg = false
	visor.disable_3d = true
	visor.render_target_update_mode = SubViewport.UPDATE_ONCE
	visor.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var desenho := ExploreTerrenoMipedim.new()
	desenho.cx = x
	desenho.cy = y
	desenho.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	visor.add_child(desenho)
	var origem := Vector2(x, y) * ExploreMundoMipedim.PEDACO
	var pedaco := Rect2(origem, Vector2(512, 512))
	# Cristas de vento só fora das dunas; as dunas, só dentro delas.
	var fora_das_dunas := [
		pedaco.intersection(Rect2(0, 0, ExploreMundoMipedim.LARGURA, ExploreMundoMipedim.DUNAS.position.y)),
		pedaco.intersection(Rect2(0, ExploreMundoMipedim.DUNAS.position.y,
			ExploreMundoMipedim.DUNAS.position.x, ExploreMundoMipedim.ALTURA)),
	]
	for r in fora_das_dunas:
		if r.has_area():
			visor.add_child(_recorte(r, origem, "cristas", x, y))
	var dunas := pedaco.intersection(ExploreMundoMipedim.DUNAS)
	if dunas.has_area():
		visor.add_child(_recorte(dunas, origem, "dunas", x, y))
	var oasis := ExploreTerrenoMipedim.new()
	oasis.cx = x
	oasis.cy = y
	oasis.set_meta("parte", "oasis")
	oasis.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	visor.add_child(oasis)
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.position = origem
	sprite.texture = visor.get_texture()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.add_child(visor)
	return sprite


static func _recorte(r: Rect2, origem: Vector2, parte: String, x: int, y: int) -> Control:
	var recorte := Control.new()
	recorte.clip_contents = true
	recorte.position = r.position - origem
	recorte.size = r.size
	recorte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := ExploreTerrenoMipedim.new()
	d.cx = x
	d.cy = y
	d.set_meta("parte", parte)
	d.position = -(r.position - origem)
	recorte.add_child(d)
	return recorte


func _limites() -> Rect2:
	return Rect2(Vector2(cx, cy) * ExploreMundoMipedim.PEDACO, Vector2(512, 512))


func _draw() -> void:
	var b := _limites()
	draw_set_transform(-b.position)
	match get_meta("parte", "areia"):
		"areia": _desenhar_areia(b)
		"cristas": _desenhar_cristas(b)
		"dunas": _desenhar_dunas(b)
		"oasis":
			if b.intersects(REGIAO_DO_OASIS):
				_desenhar_oasis()
			_desenhar_pedras(b)


static func _retangulo(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
		Vector2(r.position.x, r.end.y)])


# Um polígono com textura repetida a cada 64 unidades do mundo.
func _ladrilhar(pontos: PackedVector2Array, textura: Texture2D) -> void:
	var uvs := PackedVector2Array()
	for p in pontos:
		uvs.append(p / 64.0)
	draw_colored_polygon(pontos, Color.WHITE, uvs, textura)


func _desenhar_areia(b: Rect2) -> void:
	_ladrilhar(_retangulo(b.grow(1)), _areia)


func _desenhar_cristas(b: Rect2) -> void:
	for linha in range(int(floor((b.position.y - 80) / 180.0)), int(ceil((b.end.y + 80) / 180.0)) + 1):
		var crista := PackedVector2Array()
		var x := b.position.x - 32
		while x <= b.end.x + 32:
			crista.append(Vector2(x, linha * 180 + sin(x / 280.0 + linha * 0.9) * 38))
			x += 32
		draw_polyline(crista, Color(0xAB692C30), 18)
		draw_polyline(crista, Color(0xFFE49B88), 2)


func _desenhar_dunas(b: Rect2) -> void:
	for linha in range(int(floor((b.position.y - 230) / 310.0)), int(ceil((b.end.y + 150) / 310.0)) + 1):
		var crista := func(x: float) -> float: return linha * 310 + sin(x / 580.0 + linha * 0.87) * 115
		var esquerda := b.position.x - 64
		var direita := b.end.x + 64
		var topo := PackedVector2Array()
		var x := esquerda
		while x <= direita:
			topo.append(Vector2(x, crista.call(x)))
			x += 32
		var face := topo.duplicate()
		x = direita
		while x >= esquerda:
			face.append(Vector2(x, crista.call(x) + 105 + sin(x / 370.0 + linha) * 22))
			x -= 32
		# Degradê vertical da face da duna (claro em cima, sombra embaixo).
		var cores := PackedColorArray()
		var y0 := linha * 310 - 100.0
		var y1 := linha * 310 + 220.0
		for p in face:
			var t := clampf((p.y - y0) / (y1 - y0), 0, 1)
			cores.append(Color(0xFFF0AC22).lerp(Color(0xBD6E2877), t))
		draw_polygon(face, cores)
		draw_polyline(topo, Color(0xFFE4A0BB), 3)


func _desenhar_oasis() -> void:
	draw_colored_polygon(ExploreMundoMipedim.contorno_da_margem, Color(0x7D693D88))
	_ladrilhar(ExploreMundoMipedim.contorno_da_agua, _agua)
	# Os dois vaus de areia atravessam a água.
	var d := ExploreMundoMipedim.OASIS_FIM - ExploreMundoMipedim.OASIS_INICIO
	var normal := Vector2(-d.y, d.x) / d.length()
	for t in [0.24, 0.72]:
		var p: Vector2 = ExploreMundoMipedim.OASIS_INICIO + d * t
		var a := p - normal * 340
		var c: Vector2 = p if t == ExploreMundoMipedim.TRAVESSIA_T else p + normal * 340
		var lado := (c - a).normalized().orthogonal() * 52.5
		var faixa := PackedVector2Array([a + lado, c + lado, c - lado, a - lado])
		for parte in Geometry2D.intersect_polygons(faixa, ExploreMundoMipedim.contorno_da_agua):
			draw_colored_polygon(parte, Color(0xCFBD7B88))
	_ladrilhar(ExploreMundoMipedim.contorno_do_bosque, _grama)
	var borda := Color(0x69E0D099)
	for contorno in [ExploreMundoMipedim.contorno_da_agua, ExploreMundoMipedim.contorno_do_bosque]:
		var fechado: PackedVector2Array = contorno.duplicate()
		fechado.append(contorno[0])
		draw_polyline(fechado, borda, 2)


# As três pedras baixas da travessia, recortadas do topo de uma pedra do atlas.
const _FORMAS := [
	[Vector2(.06, .38), Vector2(.18, .15), Vector2(.65, .06), Vector2(.94, .26),
		Vector2(.98, .59), Vector2(.78, .9), Vector2(.28, .95), Vector2(.02, .67)],
	[Vector2(.08, .25), Vector2(.5, .02), Vector2(.9, .18), Vector2(.98, .62),
		Vector2(.69, .95), Vector2(.17, .88), Vector2(.02, .6)],
	[Vector2(.1, .18), Vector2(.43, .02), Vector2(.78, .1), Vector2(1, .39),
		Vector2(.91, .8), Vector2(.6, .98), Vector2(.24, .92), Vector2(.02, .54)],
]


func _desenhar_pedras(b: Rect2) -> void:
	var celula := fonte(13)
	var topo := Rect2(celula.position.x + celula.size.x * 0.28, celula.position.y + celula.size.y * 0.35,
		celula.size.x * 0.44, celula.size.y * 0.18)
	var tam_atlas := Vector2(ATLAS.get_width(), ATLAS.get_height())
	for i in ExploreMundoMipedim.pedras_do_rio.size():
		var pedra := ExploreMundoMipedim.pedra_do_rio(i)
		if not pedra.intersects(b):
			continue
		var forma := PackedVector2Array()
		var uvs := PackedVector2Array()
		var sombra := PackedVector2Array()
		for f in _FORMAS[i]:
			var p: Vector2 = pedra.position + f * pedra.size
			forma.append(p)
			sombra.append(p + Vector2(0, 3))
			uvs.append((topo.position + f * topo.size) / tam_atlas)
		draw_colored_polygon(sombra, Color(0x4D584677))
		draw_colored_polygon(forma, Color.WHITE, uvs, ATLAS)
		var fechado := forma.duplicate()
		fechado.append(forma[0])
		draw_polyline(fechado, Color("b9853d"), 1.2)
