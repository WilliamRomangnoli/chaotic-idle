class_name ExploreMapaTiled
extends RefCounted
## Mapa feito em tiles de 32 x 32 no Tiled (arquivo .tmj). É o sistema de todos
## os mapas novos (docs/MAPAS.md). Lê do .tmj:
##   - camada "chao": um tile por casa, tirado da folha (tileset) do mapa;
##   - camada "colisao": casas onde não se anda (qualquer tile = bloqueado);
##   - objeto "entrada": onde o personagem chega.
## Se a pasta tiver pecas.json, as peças (árvores, pedras, flores...) vêm dele:
## cada uma com o nome da imagem (pasta pecas/), a base no chão, a escala e se
## é espelhada. As borboletas dele viram bichos que voam (ExploreBorboleta).
## O chão é desenhado em pedaços de 16 x 16 casas (512 pontos), e só os pedaços
## perto da tela existem, como nos outros mapas de Perim. A folha de tiles fica
## fora do pacote do site e é baixada quando o mapa abre (ExploreLocalTextures).

const T := 32
const PEDACO := 512

var id: String
var titulo: String
var nome_curto: String
var pasta: String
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
var cor_de_fundo := Color("16240f")
## Sombra de nuvens passando (SombraDasNuvens); por enquanto só na Floresta da Vida.
var sombra_de_nuvens := false
## Neve caindo em volta do personagem (NeveCaindo); nas Planícies Glaciais.
var neve := false
var chegada: Vector2
## O "Observar área" (perim.gd); vazio = o mapa não tem.
var mirante := {}
## Com fundo (geleira), o chão não pinta a cor de fundo: o vazio das folhas é transparente.
var _tem_fundo := false
var minimapa: Texture2D

var casas_x := 0
var casas_y := 0
var _chao := PackedInt32Array()      # tile de cada casa (0 = vazia), já sem os bits de espelho
var _bloqueio := PackedByteArray()   # 1 = não se anda
## As folhas de tiles do chão (um mapa grande tem várias, de até 2048 px):
## a imagem, o primeiro gid e as colunas de cada uma.
var _folhas: Array[Texture2D] = []
var _primeiros := PackedInt32Array()
var _colunas_folha := PackedInt32Array()
var _por_pedaco := {}               # pedaço de 512 -> peças (ExploreObjetoDoDeserto)
var _borboletas: Array[Vector2] = []
## Colisão desenhada pelo formato das sprites (ferramentas/floresta_da_vida_colisao.py):
## 1 = livre, uma casa a cada _passo pontos; uma para quem anda, outra para quem voa.
var _anda := PackedByteArray()
var _voa := PackedByteArray()
var _passo := 4.0
var _largura_col := 0
## Onde dá para se esconder (as folhas enroladas): o centro de cada uma.
var _abrigos: Array[Vector2] = []
## Quanto da largura de cada peça bloqueia (o resto se atravessa; 0 = não bloqueia).
const BASES := {"arvore": 0.22, "arvore_grande_oca": 0.5, "tronco_caido": 0.45,
	"cachoeira_com_lago": 0.85, "cristal_azul": 0.45,
	# Planícies Glaciais (a colisão de verdade vem do colisao.bin)
	"cristal": 0.35, "pedra_gelo": 0.45, "pinheiro": 0.18, "penhasco_bloco": 0.8,
	"penhasco_lado": 0.8, "paredao_esquerda": 0.9, "paredao_meio": 0.9, "paredao_direita": 0.9}


func _init(id_do_mapa: String, nome_da_pasta: String, titulo_do_mapa: String, curto: String) -> void:
	id = id_do_mapa
	titulo = titulo_do_mapa
	nome_curto = curto
	pasta = "res://modes/exploration/maps/data/mapas_tiled/%s/" % nome_da_pasta
	sombra_de_nuvens = nome_da_pasta == "floresta_da_vida"
	neve = nome_da_pasta == "planicies_glaciais"
	if neve:
		cor_de_fundo = Color("afd2f0")   # névoa azul (a geleira em volta fica por trás do chão)
		# "Observar área" de frente para o paredão: a câmera sobe e mostra o paredão
		# inteiro, as montanhas e um pedaço do chão. De longe aparece a foto pronta
		# (ferramentas/planicies_glaciais/panorama.py), baixada só quando o botão é apertado.
		mirante = {
			ponto = Vector2(2493, 1097),
			quadro = Rect2(400, 0, 4200, 1940),
			duracao = 10.0,
			panorama = pasta + "panorama.webp",
			panorama_rect = Rect2(0, 0, 5016, 3343),
			# celular em pé: a mesma foto; a câmera mostra uma faixa e passeia de um lado
			# do paredão ao outro
			largura_retrato = 1500.0,
			passeio_retrato = 1650.0,
			baixar_ao_apertar = true,
		}
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta + nome_da_pasta + ".tmj"))
	casas_x = int(dados.width)
	casas_y = int(dados.height)
	largura = casas_x * T
	altura = casas_y * T
	colunas = ceili(largura / PEDACO)
	linhas = ceili(altura / PEDACO)
	chegada = Vector2(largura / 2, altura / 2)
	minimapa = load(pasta + "minimapa.png")
	# as folhas do chão; a de colisão é só para o editor
	for conj in dados.tilesets:
		if str(conj.name) == "colisao":
			continue
		_folhas.append(ExploreLocalTextures.textura(pasta + str(conj.image)))
		_primeiros.append(int(conj.firstgid))
		_colunas_folha.append(int(conj.columns))
	_bloqueio.resize(casas_x * casas_y)
	for camada in dados.layers:
		if camada.type == "tilelayer" and camada.name == "chao":
			_chao.resize(casas_x * casas_y)
			for i in camada.data.size():
				_chao[i] = int(camada.data[i]) & 0x1FFFFFFF
		elif camada.type == "tilelayer" and camada.name == "colisao":
			for i in camada.data.size():
				_bloqueio[i] = 1 if int(camada.data[i]) != 0 else 0
		elif camada.type == "objectgroup":
			for o in camada.objects:
				if str(o.get("type", "")) == "entrada" or str(o.get("name", "")) == "entrada":
					chegada = Vector2(float(o.x), float(o.y))
	if FileAccess.file_exists(pasta + "pecas.json"):
		_carregar_pecas(JSON.parse_string(FileAccess.get_file_as_string(pasta + "pecas.json")))
	if FileAccess.file_exists(pasta + "colisao.json"):
		var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta + "colisao.json"))
		_passo = float(c.passo)
		_largura_col = int(c.largura)
		var n := _largura_col * int(c.altura)
		_anda = FileAccess.get_file_as_bytes(pasta + "colisao.bin").decompress(n, FileAccess.COMPRESSION_DEFLATE)
		_voa = FileAccess.get_file_as_bytes(pasta + "voo.bin").decompress(n, FileAccess.COMPRESSION_DEFLATE)


func _carregar_pecas(lista: Array) -> void:
	var texturas := {}
	var usam := {}
	var n := 0
	for p in lista:
		var nome: String = p.nome
		var pes := Vector2(p.x, p.y)
		if nome.begins_with("borboleta"):
			_borboletas.append(pes)
			continue
		if not texturas.has(nome):
			# no site, cada imagem é baixada quando o mapa abre (ExploreLocalTextures)
			var t := ExploreLocalTextures.textura(pasta + "pecas/%s.webp" % nome)
			texturas[nome] = t
			usam[nome] = []
			if t != null and not ExploreLocalTextures.pronta(t):
				var lista_do_nome: Array = usam[nome]
				t.changed.connect(func() -> void:
					for o in lista_do_nome:
						o.fonte = Rect2(Vector2.ZERO, t.get_size()))
		var tex: Texture2D = texturas[nome]
		if tex == null:
			continue
		# o tamanho vem do pecas.json (w, h) ou da lista abaixo (no site a imagem chega depois)
		var tam: Vector2 = Vector2(float(p.w), float(p.h)) if p.has("w") else _TAMANHOS.get(nome, tex.get_size())
		var arte: Vector2 = tam * float(p.escala)
		var tipo := nome.rstrip("0123456789").trim_suffix("_")
		var arco := tipo == "arvore_grande_arco"
		# a árvore em arco usa o tipo 11 (duas pernas; passa-se por baixo do meio)
		var o := ExploreObjetoDoDeserto.new("%s-%d" % [id, n], 11 if arco else 0, pes, arte.x)
		n += 1
		o.textura = tex
		o.fonte = Rect2(Vector2.ZERO, tex.get_size())
		usam[nome].append(o)
		o.arte_pronta = Rect2(pes - Vector2(arte.x / 2, arte.y), arte)
		o.virado = bool(p.espelho)
		o.ordem = float(p.get("ordem", 0.0))
		o.miudo = arte.y < 90.0
		o._cobertura = false
		var fracao: float = BASES.get(tipo, 0.0)
		o._solido = arco or fracao > 0.0
		var base_w: float = arte.x * maxf(fracao, 0.1)
		var base_h := maxf(12.0, base_w * (0.5 if tipo == "cachoeira_com_lago" else 0.38))
		o.base_pronta = Rect2(pes - Vector2(base_w / 2, base_h * 0.75), Vector2(base_w, base_h))
		o.especie = "arvore" if tipo.begins_with("arvore") else ("cachoeira" if tipo == "cachoeira_com_lago" else "objeto")
		if tipo == "planta_carnivora":
			o.especie = "carnivora"  # balança para frente e para trás (shader)
		if tipo == "folha_tubo":
			_abrigos.append(pes - Vector2(0, arte.y * 0.3))
		elif tipo == "arvore_grande_oca":
			_abrigos.append(pes - Vector2(0, 16))  # o buraco no pé da árvore
		# a peça entra em todo pedaço que o desenho dela cobre (não só no do pé):
		# assim uma peça enorme (o paredão das Planícies Glaciais) não some quando o
		# pé dela está longe da tela, e o que está fora da tela continua sem desenhar
		var r: Rect2 = o.arte_pronta
		for ky in range(int(floor(r.position.y / PEDACO)), int(floor(r.end.y / PEDACO)) + 1):
			for kx in range(int(floor(r.position.x / PEDACO)), int(floor(r.end.x / PEDACO)) + 1):
				var k := Vector2i(kx, ky)
				if not _por_pedaco.has(k):
					_por_pedaco[k] = []
				_por_pedaco[k].append(o)


## O tamanho original de cada imagem (no site ela chega depois, e o tamanho
## precisa ser conhecido antes, para a colisão e o desenho). O planalto
## bloqueia pela camada de colisão do .tmj, não por aqui.
const _TAMANHOS := {
	"arvore_1": Vector2(128, 142), "arvore_2": Vector2(128, 148), "arvore_3": Vector2(128, 166),
	"arvore_4": Vector2(128, 132), "arvore_grande_oca_1": Vector2(256, 316),
	"arvore_grande_arco_1": Vector2(192, 234), "tronco_caido_1": Vector2(192, 230),
	"cachoeira_com_lago_1": Vector2(256, 206), "cristal_azul_1": Vector2(64, 80),
	"moita_roxa_1": Vector2(64, 56), "moita_roxa_2": Vector2(64, 58),
	"moita_branca_1": Vector2(64, 56), "moita_branca_2": Vector2(64, 56),
	"moita_amarela_1": Vector2(64, 56), "moita_amarela_2": Vector2(64, 58),
	"planalto_1": Vector2(1079, 684),
	"arvore_borboletas_1": Vector2(192, 268), "arvore_lanternas_1": Vector2(192, 298),
	"arvore_espiral_1": Vector2(160, 264), "dente_de_leao_1": Vector2(56, 93),
	"dente_de_leao_2": Vector2(56, 102), "flor_sino_1": Vector2(72, 107), "flor_sino_2": Vector2(72, 98),
	"planta_carnivora_1": Vector2(128, 133), "planta_carnivora_2": Vector2(128, 131),
	"flor_olho_1": Vector2(128, 224), "flor_olho_2": Vector2(96, 120), "lotus_1": Vector2(128, 95),
	"folha_tubo_1": Vector2(96, 70), "folha_chapeu_1": Vector2(80, 114),
}


## Os bichos do mapa (as borboletas), criados quando o mapa abre.
func bichos() -> Array:
	var lista := []
	for p in _borboletas:
		var b := ExploreBorboleta.new()
		b.position = p
		b.casa = p
		lista.append(b)
	return lista


func _perto(p: Vector2) -> Array:
	var lista := []
	for y in range(int(floor((p.y - 160) / PEDACO)), int(floor((p.y + 160) / PEDACO)) + 1):
		for x in range(int(floor((p.x - 160) / PEDACO)), int(floor((p.x + 160) / PEDACO)) + 1):
			lista.append_array(objetos(x, y))
	return lista


func objetos(cx: int, cy: int) -> Array:
	return _por_pedaco.get(Vector2i(cx, cy), [])


func _bloqueada(p: Vector2) -> bool:
	var x := int(floor(p.x / T))
	var y := int(floor(p.y / T))
	if x < 0 or y < 0 or x >= casas_x or y >= casas_y:
		return true
	return _bloqueio[y * casas_x + x] == 1


func terreno_permite(p: Vector2) -> bool:
	return not _bloqueada(p)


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
	# a pegada do personagem (10 x 6): as quatro pontas precisam estar livres
	for c in [Vector2(-5, -3), Vector2(5, -3), Vector2(-5, 3), Vector2(5, 3)]:
		if _bloqueada(p + c):
			return false
	var pes := Rect2(p - Vector2(5, 3), Vector2(10, 6))
	for o in _perto(p):
		if o.bloqueia(pes):
			return false
	return true


func pode_ficar_fechado(p: Vector2) -> bool:
	return pode_ficar(p)


## Voando passa por cima de quase tudo; as árvores grandes (como o pilar de
## cristal da caverna) e a mata da borda continuam bloqueando.
func pode_sobrevoar(p: Vector2, _altitude: float) -> bool:
	if not _voa.is_empty():
		for c in [Vector2(-5, -3), Vector2(5, -3), Vector2(-5, 3), Vector2(5, 3)]:
			if not _livre(_voa, p + c):
				return false
		return true
	return p.x > 40 and p.y > 40 and p.x < largura - 40 and p.y < altura - 40


## A folha enrolada mais perto (dá para entrar e esperar escondido), ou null.
func esconderijo_perto(pes: Vector2):
	for a in _abrigos:
		if a.distance_squared_to(pes) < 70.0 * 70.0:
			return a
	return null


func raso(_p: Vector2) -> bool:
	return false


func zona(_p: Vector2) -> String:
	return titulo


func brilho_na_agua(_p: Vector2) -> bool:
	return false


## O que fica atrás do chão (a geleira em volta das Planícies Glaciais), ou null.
func criar_fundo() -> Node2D:
	_tem_fundo = FileAccess.file_exists(pasta + "geleira.json")
	return ExploreGeleiraEmVolta.carregar(self)


func criar_chao(cx: int, cy: int) -> Node2D:
	var c := ChaoDeTiles.new()
	c.mapa = self
	c.pedaco = Vector2i(cx, cy)
	c.position = Vector2(cx, cy) * PEDACO
	return c


func desenhar_minimapa(c: CanvasItem, r: Rect2) -> void:
	c.draw_texture_rect(minimapa, r, false, Color(1, 1, 1, 0.92))


## Um pedaço do chão: desenha as 16 x 16 casas dele, cada uma com o seu tile.
class ChaoDeTiles extends Node2D:
	var mapa: ExploreMapaTiled
	var pedaco: Vector2i

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# no site as folhas chegam depois: redesenha quando cada uma chegar
		for f in mapa._folhas:
			if f != null and not ExploreLocalTextures.pronta(f):
				f.changed.connect(queue_redraw)

	func _draw() -> void:
		var n := PEDACO / T
		var x0 := pedaco.x * n
		var y0 := pedaco.y * n
		if not mapa._tem_fundo:
			draw_rect(Rect2(Vector2.ZERO, Vector2(PEDACO, PEDACO)), mapa.cor_de_fundo)
		for y in range(y0, mini(y0 + n, mapa.casas_y)):
			for x in range(x0, mini(x0 + n, mapa.casas_x)):
				var g := mapa._chao[y * mapa.casas_x + x]
				if g <= 0:
					continue
				var k := mapa._primeiros.size() - 1
				while k > 0 and mapa._primeiros[k] > g:
					k -= 1
				var folha := mapa._folhas[k]
				if folha == null or not ExploreLocalTextures.pronta(folha):
					continue
				var i := g - mapa._primeiros[k]
				var c := mapa._colunas_folha[k]
				var fonte := Rect2((i % c) * T, (i / c) * T, T, T)
				draw_texture_rect_region(folha, Rect2((x - x0) * T, (y - y0) * T, T, T), fonte)
