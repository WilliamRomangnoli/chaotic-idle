class_name ExploreMapaExportado
extends RefCounted
## Um mapa de Perim exportado do Flutter (test/export_godot_perim_test.dart):
## o chão já desenhado em pedaços de 512, os objetos, a colisão medida ponto
## a ponto, as regiões e o minimapa. Assim o mapa fica igual ao do Flutter
## sem reescrever todo o desenho.

const PASTA := "res://modes/exploration/maps/data/perim_exportado/"

var pasta := ""
var _nome := ""
var id := ""
var titulo := ""
var nome_curto := ""
var largura := 0.0
var altura := 0.0
var colunas := 0
var linhas := 0
var chegada := Vector2.ZERO
var marcos: Array = []
var cor_de_fundo := Color("426b3a")
var minimapa: Texture2D

var _passo := 2.0
var _colisao := PackedByteArray()
var _largura_colisao := 0
var _clareira := PackedByteArray()
var _clareira_rect := Rect2i()
var _terreno := PackedByteArray()
var _molhado := PackedByteArray()
var _largura_molhado := 0
var _zonas: Dictionary
var _objetos := {}
var _dados_dos_objetos: Dictionary
var _texturas := {}
var copas: Array = []
var clareira_aberta := false
var pecas: Array = []  # dicionários (ExplorePecas.criar)
var teto: Array = []
var reflexos: Array = []
var anel := {}
var altura_do_voo := 152.0
var _voo := PackedByteArray()
var _regiao_de_voo := PackedByteArray()
var dados_extras := {}


func _init(nome: String, curto: String) -> void:
	_nome = nome
	pasta = PASTA + nome + "/"
	nome_curto = curto
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta + "mapa.json"))
	id = dados.id
	titulo = dados.titulo
	largura = dados.largura
	altura = dados.altura
	colunas = ceili(largura / dados.pedaco)
	linhas = ceili(altura / dados.pedaco)
	chegada = Vector2(dados.chegada[0], dados.chegada[1])
	_passo = dados.passo_da_colisao
	for m in dados.marcos:
		marcos.append({id = m.id, nome = m.nome, ponto = Vector2(m.ponto[0], m.ponto[1]), texto = m.texto})
	_zonas = dados.zonas
	_dados_dos_objetos = dados.objetos
	for c in dados.copas:
		copas.append(_criar_objeto(c))
	_largura_colisao = int(largura / _passo)
	_colisao = _ler_mascara("colisao.bin", _largura_colisao * int(altura / _passo))
	if dados.has("clareira_aberta"):
		var r: Array = dados.clareira_aberta
		_clareira_rect = Rect2i(r[0], r[1], r[2], r[3])
		_clareira = _ler_mascara("colisao_clareira_aberta.bin", r[2] * r[3])
	_largura_molhado = int(largura / 4.0)
	if FileAccess.file_exists(pasta + "molhado.bin"):
		_molhado = _ler_mascara("molhado.bin", _largura_molhado * int(altura / 4.0))
	if FileAccess.file_exists(pasta + "terreno.bin"):
		_terreno = _ler_mascara("terreno.bin", _largura_molhado * int(altura / 4.0))
	minimapa = load(pasta + "minimapa.png")
	if dados.has("cor_de_fundo"):
		cor_de_fundo = Color(dados.cor_de_fundo)
	if FileAccess.file_exists(pasta + "voo.bin"):
		_voo = _ler_mascara("voo.bin", _largura_colisao * int(altura / _passo))
	if FileAccess.file_exists(pasta + "regiao_de_voo.bin"):
		_regiao_de_voo = _ler_mascara("regiao_de_voo.bin", int(largura / 8.0) * int(altura / 8.0))
	pecas = dados.get("pecas", [])
	teto = dados.get("teto", [])
	reflexos = dados.get("reflexos", [])
	anel = dados.get("anel", {})
	altura_do_voo = dados.get("altura_do_voo", 152.0)
	dados_extras = dados


func _ler_mascara(arquivo: String, tamanho: int) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(pasta + arquivo).decompress(tamanho, FileAccess.COMPRESSION_DEFLATE)


func textura(caminho: String) -> Texture2D:
	if not _texturas.has(caminho):
		_texturas[caminho] = load(caminho)
	return _texturas[caminho]


func _criar_objeto(d: Dictionary) -> ExploreObjetoDoDeserto:
	var o := ExploreObjetoDoDeserto.new(d.id, int(d.kind), Vector2(d.pes[0], d.pes[1]), d.largura)
	o.especie = d.tipo
	o.arte_pronta = Rect2(d.arte[0], d.arte[1], d.arte[2], d.arte[3])
	o.base_pronta = Rect2(d.base[0], d.base[1], d.base[2], d.base[3])
	o._solido = d.solido
	o._cobertura = d.cobertura
	if d.has("fonte"):
		o.fonte = Rect2(d.fonte[0], d.fonte[1], d.fonte[2], d.fonte[3])
		o.textura = textura("res://modes/exploration/maps/data/images/cordac_props.webp")
	return o


func objetos(cx: int, cy: int) -> Array:
	var chave := "%d_%d" % [cx, cy]
	if not _objetos.has(chave):
		var lista := []
		for d in _dados_dos_objetos.get(chave, []):
			lista.append(_criar_objeto(d))
		_objetos[chave] = lista
	return _objetos[chave]


## O terreno sozinho, sem objetos (CordacWorld.terrainAllows), 4 por casa.
func terreno_permite(p: Vector2) -> bool:
	var x := int(round(p.x / 4.0))
	var y := int(round(p.y / 4.0))
	var i := y * _largura_molhado + x
	return x >= 0 and x < _largura_molhado and i >= 0 and i < _terreno.size() and _terreno[i] == 1


## Com o portão da clareira sempre fechado (quem não é o jogador).
func pode_ficar_fechado(p: Vector2) -> bool:
	var antes := clareira_aberta
	clareira_aberta = false
	var livre := pode_ficar(p)
	clareira_aberta = antes
	return livre


func pode_ficar(p: Vector2) -> bool:
	var x := int(round(p.x / _passo))
	var y := int(round(p.y / _passo))
	if x < 0 or y < 0 or x >= _largura_colisao or y * _largura_colisao >= _colisao.size():
		return false
	if clareira_aberta and _clareira_rect.has_point(Vector2i(x, y)):
		return _clareira[(y - _clareira_rect.position.y) * _clareira_rect.size.x
			+ (x - _clareira_rect.position.x)] == 1
	return _colisao[y * _largura_colisao + x] == 1


## Pode voar por cima deste ponto, já na altura de voo (PerimGame._canOverfly).
func pode_sobrevoar(p: Vector2, altitude: float) -> bool:
	if not _regiao_de_voo.is_empty():
		var rx := int(round(p.x / 8.0))
		var ry := int(round(p.y / 8.0))
		var w := int(largura / 8.0)
		if rx < 0 or ry < 0 or rx >= w or ry * w + rx >= _regiao_de_voo.size() or _regiao_de_voo[ry * w + rx] != 1:
			return false
		# Um objeto sólido mais alto que o voo ainda bloqueia (menos as árvores).
		var pes := Rect2(p - Vector2(5, 3), Vector2(10, 6))
		for y in range(int(floor((p.y - 70) / 512.0)), int(floor((p.y + 70) / 512.0)) + 1):
			for x in range(int(floor((p.x - 70) / 512.0)), int(floor((p.x + 70) / 512.0)) + 1):
				for o in objetos(x, y):
					if o.solido() and o.especie != "arvore" and o.pes.y - o.arte().position.y > altitude and o.bloqueia(pes):
						return false
		return true
	if _voo.is_empty():
		return pode_ficar(p)
	var x := int(round(p.x / _passo))
	var y := int(round(p.y / _passo))
	if x < 0 or y < 0 or x >= _largura_colisao or y * _largura_colisao >= _voo.size():
		return false
	return _voo[y * _largura_colisao + x] == 1


func raso(p: Vector2) -> bool:
	if _molhado.is_empty():
		return false
	var x := int(p.x / 4.0)
	var y := int(p.y / 4.0)
	var i := y * _largura_molhado + x
	return x >= 0 and x < _largura_molhado and i >= 0 and i < _molhado.size() and _molhado[i] == 1


func zona(p: Vector2) -> String:
	var celula: float = _zonas.celula
	var x := clampi(int(p.x / celula), 0, int(_zonas.colunas) - 1)
	var y := clampi(int(p.y / celula), 0, int(altura / celula) - 1)
	return _zonas.nomes[int(_zonas.mapa[y * int(_zonas.colunas) + x])]


func brilho_na_agua(_p: Vector2) -> bool:
	return false


func criar_chao(cx: int, cy: int) -> Node2D:
	var chao := ChaoBaixado.new()
	chao.caminho = "perim_exportado/%s/chao/%d_%d.webp" % [_nome, cx, cy]
	chao.position = Vector2(cx, cy) * 512.0 - Vector2.ONE
	chao.cor = cor_de_fundo
	return chao


func desenhar_minimapa(c: CanvasItem, r: Rect2) -> void:
	c.draw_texture_rect(minimapa, r, false)


## Um pedaço de chão. No navegador, a imagem é baixada só quando precisa
## (os 256 pedaços de Cordac juntos são grandes demais para baixar no início).
class ChaoBaixado extends Node2D:
	var caminho := ""
	var cor := Color.BLACK
	func _ready() -> void:
		var t := load("res://modes/exploration/maps/data/" + caminho) as Texture2D
		if t != null:
			var sprite := Sprite2D.new()
			sprite.texture = t
			sprite.centered = false
			add_child(sprite)
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 514, 514), cor)
