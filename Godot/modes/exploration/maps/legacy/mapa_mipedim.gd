class_name ExploreMapaMipedim
extends RefCounted
## O Oásis Mipedim, gerado em código (ExploreMundoMipedim), com a mesma "cara" dos
## mapas exportados para a cena de Perim usar os dois do mesmo jeito.

const ATLAS := preload("res://modes/exploration/maps/data/images/perim_mipedian.webp")

var id := ExploreMundoMipedim.ID
var titulo := ExploreMundoMipedim.TITULO
var nome_curto := "o oásis"
var largura := ExploreMundoMipedim.LARGURA
var altura := ExploreMundoMipedim.ALTURA
var pecas: Array = []
var teto: Array = []
var reflexos: Array = []
var anel := {}
var altura_do_voo := 152.0
var dados_extras := {}
var colunas := ExploreMundoMipedim.COLUNAS
var linhas := ExploreMundoMipedim.LINHAS
var chegada := ExploreMundoMipedim.CHEGADA
var marcos: Array = ExploreMundoMipedim.marcos
var cor_de_fundo := Color("ba7834")
var copas: Array = []


func objetos(cx: int, cy: int) -> Array:
	var lista := ExploreMundoMipedim.objetos(cx, cy)
	for o in lista:
		if o.textura == null:
			o.textura = ATLAS
			o.fonte = ExploreTerrenoMipedim.fonte(o.tipo)
	return lista


func _perto(p: Vector2) -> Array:
	var lista := []
	for y in range(int(floor((p.y - 70) / 512.0)), int(floor((p.y + 70) / 512.0)) + 1):
		for x in range(int(floor((p.x - 70) / 512.0)), int(floor((p.x + 70) / 512.0)) + 1):
			lista.append_array(ExploreMundoMipedim.objetos(x, y))
	return lista


func pode_ficar(p: Vector2) -> bool:
	if not ExploreMundoMipedim.terreno_permite(p):
		return false
	var pes := Rect2(p - Vector2(5, 3), Vector2(10, 6))
	for o in _perto(p):
		if (o.solido() or o.tipo == 11) and o.bloqueia(pes):
			return false
	return true


## Voando: dentro do mapa, e só um objeto sólido mais alto que o voo
## bloqueia (PerimGame._canOverfly).
func pode_sobrevoar(p: Vector2, altitude: float) -> bool:
	if p.x < 32 or p.y < 32 or p.x > largura - 32 or p.y > altura - 32:
		return false
	var pes := Rect2(p - Vector2(5, 3), Vector2(10, 6))
	for o in _perto(p):
		if o.solido() and o.pes.y - o.arte().position.y > altitude and o.bloqueia(pes):
			return false
	return true


func raso(p: Vector2) -> bool:
	return ExploreMundoMipedim.raso(p)


func zona(p: Vector2) -> String:
	return ExploreMundoMipedim.zona(p)


func brilho_na_agua(p: Vector2) -> bool:
	return ExploreMundoMipedim.agua(p) and not ExploreMundoMipedim.sobre_as_pedras(p)


func criar_chao(cx: int, cy: int) -> Node2D:
	return ExploreTerrenoMipedim.criar(cx, cy)


func desenhar_minimapa(c: CanvasItem, r: Rect2) -> void:
	var escala := Vector2(r.size.x / largura, r.size.y / altura)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0x73451FDD)
	caixa.set_corner_radius_all(8)
	c.draw_style_box(caixa, r)
	c.draw_set_transform(r.position, 0, escala)
	c.draw_colored_polygon(ExploreMundoMipedim.contorno_da_margem, Color("c8a553"))
	c.draw_colored_polygon(ExploreMundoMipedim.contorno_da_agua, Color("40d5c8"))
	c.draw_colored_polygon(ExploreMundoMipedim.contorno_do_bosque, Color("597a35"))
	c.draw_line(ExploreMundoMipedim.inicio_da_travessia, ExploreMundoMipedim.fim_da_travessia, Color("ffd888"), 65)
	c.draw_set_transform(Vector2.ZERO)
