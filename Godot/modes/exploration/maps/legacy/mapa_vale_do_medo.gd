class_name ExploreMapaValeDoMedo
extends RefCounted
## O Vale do Medo (Fear Valley), refeito em etapas. Etapa 2: chão com
## trilhas, abismo e lava, e as peças (árvores secas, pilares, pedras-cabeça,
## rochas com chifres, raízes, esqueletos e pedrinhas). Tudo vem de
## godot/ferramentas/gerar_vale_do_medo.py, na pasta perim_exportado (que vai
## para o GitHub, assim o site recebe os desenhos).

const ID := "pdf-p24-c04"
const PASTA := "res://modes/exploration/maps/data/perim_exportado/vale_do_medo/"
const CELULA := 256.0
const NAO_ANDA := "vl"
## Largura da base (o que bloqueia) em fração da largura da arte.
const BASES := {"arvore_seca": 0.16, "pilar_de_pedra": 0.42, "entrada_de_caverna": 0.7,
	"rocha_com_chifres": 0.62}

var id := ID
var titulo := "Vale do Medo · Submundo"
var nome_curto := "o vale"
var largura: float
var altura: float
var colunas: int
var linhas: int
var pecas: Array = []
var teto: Array = []
var reflexos: Array = []
var copas: Array = []
var anel := {}
var marcos: Array = []
var altura_do_voo := 152.0
var dados_extras := {}
var cor_de_fundo := Color("0c0606")
var chegada: Vector2
var minimapa: Texture2D
## O "Observar área": perto da luz verde, no fim da trilha do norte, a câmera
## sobe e mostra quase metade do vale. De longe aparece a foto pronta
## (ferramentas/panorama_do_mirante.py) no lugar das peças.
var mirante := {
	ponto = Vector2(6700, 1100),
	quadro = Rect2(3156, 580, 7000, 3240),
	duracao = 10.0,
	panorama = PASTA + "panorama.webp",
	panorama_rect = Rect2(2356, 330, 8600, 3740),
	# celular em pé: outra foto, estreita e alta (a câmera vê mais para cima e para baixo)
	panorama_retrato = PASTA + "panorama_retrato.webp",
	panorama_rect_retrato = Rect2(4756, 0, 3800, 7424),
}
var letras: PackedStringArray
var _grade := 64.0  # pontos por letra
var _por_pedaco := {}
## Colisão desenhada ponto a ponto (ferramentas/colisao_vale.py), como na
## Caverna de Cristal: uma para quem anda e outra para quem voa (1 = livre).
var _passo := 4.0
var _largura_col := 0
var _anda := PackedByteArray()
var _voa := PackedByteArray()


func _init() -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "layout.json"))
	largura = float(dados.largura) * CELULA
	altura = float(dados.altura) * CELULA
	colunas = ceili(largura / 512.0)
	linhas = ceili(altura / 512.0)
	letras = PackedStringArray(dados.letras)
	_grade = CELULA / float(dados.grade)
	chegada = Vector2(dados.chegada[0], dados.chegada[1])
	minimapa = load(PASTA + "minimapa.png")
	if dados.has("colisao"):
		_passo = float(dados.colisao.passo)
		_largura_col = int(dados.colisao.largura)
		var n: int = _largura_col * int(dados.colisao.altura)
		_anda = FileAccess.get_file_as_bytes(PASTA + "colisao.bin").decompress(n, FileAccess.COMPRESSION_DEFLATE)
		_voa = FileAccess.get_file_as_bytes(PASTA + "voo.bin").decompress(n, FileAccess.COMPRESSION_DEFLATE)
	var texturas := {}
	var usam := {}  # nome da peça -> objetos que usam a imagem
	var n := 0
	for p in dados.pecas:
		var nome: String = p.k
		if not texturas.has(nome):
			# no site, cada peça é baixada só quando o vale abre (ExploreLocalTextures)
			var t := ExploreLocalTextures.textura(PASTA + "pecas/%s.webp" % nome)
			texturas[nome] = t
			usam[nome] = []
			if t != null and not ExploreLocalTextures.pronta(t):
				var lista: Array = usam[nome]
				t.changed.connect(func() -> void:
					for o in lista:
						o.fonte = Rect2(Vector2.ZERO, t.get_size()))
		var tex: Texture2D = texturas[nome]
		if tex == null:
			continue
		var arte := Vector2(dados.tamanhos[nome][0], dados.tamanhos[nome][1]) * float(p.s)
		var pes := Vector2(p.x, p.y)
		var o := ExploreObjetoDoDeserto.new("vale-%d" % n, 0, pes, arte.x)
		n += 1
		o.textura = tex
		o.fonte = Rect2(Vector2.ZERO, tex.get_size())
		usam[nome].append(o)
		o.arte_pronta = Rect2(pes - Vector2(arte.x / 2, arte.y), arte)
		o.virado = bool(p.f)
		o.miudo = arte.y < 160.0
		o.rasteiro = nome.contains("raiz")
		var tipo := nome.rstrip("0123456789").trim_suffix("_")
		# pedrinha maior que o personagem também bloqueia
		var pedra_grande := tipo == "pedra" and arte.x >= 30.0
		o._solido = BASES.has(tipo) or pedra_grande
		var fracao: float = BASES.get(tipo, 0.75 if pedra_grande else 0.4)
		if nome.begins_with("fv_"):  # peças da imagem de referência
			fracao = _base_da_referencia(nome, arte)
			o._solido = fracao > 0.0
		var base_w: float = arte.x * maxf(fracao, 0.1)
		var base_h := maxf(12.0, base_w * 0.38)
		o.base_pronta = Rect2(pes - Vector2(base_w / 2, base_h * 0.75), Vector2(base_w, base_h))
		var k := Vector2i(int(pes.x / 512), int(pes.y / 512))
		if not _por_pedaco.has(k):
			_por_pedaco[k] = []
		_por_pedaco[k].append(o)


## Quanto da largura das peças novas bloqueia: árvores, troncos, pedras
## pontudas e pedras pálidas grandes bloqueiam; raízes, mato seco e o fundo não (0).
static func _base_da_referencia(nome: String, arte: Vector2) -> float:
	if nome.contains("_fundo"):
		return 0.0
	if nome.contains("arvore_grande"):
		return 0.16
	if nome.contains("tronco"):
		return 0.4
	for p in ["pedra_pontuda", "monte_verde"]:
		if nome.contains(p):
			return 0.55
	if nome.contains("pedra_palida") and arte.x >= 30.0:
		return 0.4
	return 0.0


func objetos(cx: int, cy: int) -> Array:
	return _por_pedaco.get(Vector2i(cx, cy), [])


func letra(p: Vector2) -> String:
	var x := int(p.x / _grade)
	var y := int(p.y / _grade)
	if x < 0 or y < 0 or y >= letras.size() or x >= letras[y].length():
		return "v"
	return letras[y][x]


func terreno_permite(p: Vector2) -> bool:
	return not letra(p) in "vl"


func _perto(p: Vector2) -> Array:
	var lista := []
	for y in range(int(floor((p.y - 80) / 512.0)), int(floor((p.y + 80) / 512.0)) + 1):
		for x in range(int(floor((p.x - 80) / 512.0)), int(floor((p.x + 80) / 512.0)) + 1):
			lista.append_array(objetos(x, y))
	return lista


func _livre(mascara: PackedByteArray, p: Vector2) -> bool:
	var x := int(p.x / _passo)
	var y := int(p.y / _passo)
	var i := y * _largura_col + x
	return x >= 0 and y >= 0 and x < _largura_col and i < mascara.size() and mascara[i] == 1


func pode_ficar(p: Vector2) -> bool:
	if not _anda.is_empty():
		# a pegada do personagem (10 x 6): as quatro pontas precisam estar livres
		for c in [Vector2(-5, -3), Vector2(5, -3), Vector2(-5, 3), Vector2(5, 3)]:
			if not _livre(_anda, p + c):
				return false
		return true
	if not terreno_permite(p):
		return false
	var pes := Rect2(p - Vector2(5, 3), Vector2(10, 6))
	for o in _perto(p):
		if o.bloqueia(pes):
			return false
	return true


func pode_ficar_fechado(p: Vector2) -> bool:
	return pode_ficar(p)


## Voando passa por cima do que é mais baixo que o voo; o que é mais alto
## (árvores, pilares, pedras-cabeça, rochas com chifres) continua bloqueando.
func pode_sobrevoar(p: Vector2, altitude: float) -> bool:
	if not _voa.is_empty():
		for c in [Vector2(-5, -3), Vector2(5, -3), Vector2(-5, 3), Vector2(5, 3)]:
			if not _livre(_voa, p + c):
				return false
		return true
	if p.x < 40 or p.y < 40 or p.x > largura - 40 or p.y > altura - 40:
		return false
	var pes := Rect2(p - Vector2(5, 3), Vector2(10, 6))
	for o in _perto(p):
		if o.arte_pronta.size.y > altitude + 20 and o.bloqueia(pes):
			return false
	return true


func raso(_p: Vector2) -> bool:
	return false


func zona(p: Vector2) -> String:
	match letra(p):
		"n": return "Várzea da névoa"
		"c": return "Trilha de pedra"
		"t": return "Terra seca"
	return "Pedras escuras"


func brilho_na_agua(_p: Vector2) -> bool:
	return false


## O chão: as texturas do Flow já costuradas, em pedaços de 512 pontos que o
## jogo baixa só quando precisa (igual aos outros mapas de Perim).
func criar_chao(cx: int, cy: int) -> Node2D:
	var chao := ExploreMapaExportado.ChaoBaixado.new()
	chao.caminho = "perim_exportado/vale_do_medo/chao/%d_%d.webp" % [cx, cy]
	chao.position = Vector2(cx, cy) * 512.0 - Vector2.ONE
	chao.cor = cor_de_fundo
	return chao


func desenhar_minimapa(c: CanvasItem, r: Rect2) -> void:
	c.draw_texture_rect(minimapa, r, false, Color(1, 1, 1, 0.92))
