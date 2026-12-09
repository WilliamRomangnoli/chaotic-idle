extends RefCounted
const AleatorioDart = preload("res://modes/exploration/world_life/aleatorio_dart.gd")
## A agenda dos moradores: onde cada um deve estar em cada hora do jogo.
## Copiada de lib/game/npc_life.dart e lib/game/npc_housing.dart.
##
## A agenda depende só do dia e da hora. Com o mesmo sorteio do Flutter
## (AleatorioDart), as duas versões mandam os moradores aos mesmos lugares.
##
## Um compromisso é um Dictionary com: area, ponto (Vector2), atividade
## (nome em inglês, como no Flutter), casa (int ou null), escondido, grupo e
## direcao (int ou null).

const MEETINGS_DO_BOSQUE := [Vector2(200, 136), Vector2(480, 280), Vector2(308, 376)]
const LUGARES_EM_CASA := [
	Vector2(56, 120), Vector2(96, 120), Vector2(152, 120), Vector2(192, 120),
	Vector2(240, 120), Vector2(312, 120), Vector2(168, 208), Vector2(192, 248),
	Vector2(144, 248), Vector2(80, 240), Vector2(312, 244), Vector2(48, 276),
	Vector2(264, 264), Vector2(224, 276), Vector2(120, 276), Vector2(320, 284),
]
const SALA_DE_VISITA := Vector2(192, 224)

var lista: Array = []  # moradores que seguem a agenda (Dictionary do mundo.json)
var _indice := {}
var _camas := {}  # id -> {casa, cama}
var _sem_quarto: Array = []
var _anfitrioes: Array = []
var _ordens := {}
var _tamanhos := {}
var _planos_da_noite := {}

var porta_da_escola: Vector2
var encontros_da_escola: Array = []
var encontros_da_cidade: Array = []
var encontros_dos_jardins: Array = []
var centro_da_quadra: Vector2
var camas: Array = []
var pontos_sem_quarto: Array = []


func _init(todos: Array, constantes: Dictionary) -> void:
	for n in todos:
		if participa(n.id):
			_indice[n.id] = lista.size()
			lista.append(n)
	porta_da_escola = _v(constantes.porta_da_escola)
	for p in constantes.encontros_da_escola:
		encontros_da_escola.append(_v(p))
	for p in constantes.encontros_dos_jardins:
		encontros_dos_jardins.append(_v(p))
	encontros_da_cidade = [Vector2(296, 438), Vector2(472, 438)] + encontros_dos_jardins
	centro_da_quadra = _v(constantes.centro_da_quadra)
	for p in constantes.camas:
		camas.append(_v(p))
	var norte: float = constantes.cidade_extensao_norte
	for y in [560, 608, 656]:
		for x in [240, 288, 336, 432, 480, 528]:
			if y == 608 and (x == 336 or x == 432):
				continue
			if y == 656 and x == 336:
				continue
			pontos_sem_quarto.append(Vector2(x, y + norte))
	_distribuir_quartos(int(constantes.cidade_casas_habitadas))
	var casas := {}
	for n in lista:
		var c = casa_de(n)
		if c != null:
			casas[c] = true
	_anfitrioes = casas.keys()
	_anfitrioes.sort()
	AleatorioDart.embaralhar(_anfitrioes, AleatorioDart.new(2706))


static func _v(p) -> Vector2:
	return Vector2(p[0], p[1])


static func participa(id: String) -> bool:
	return id.begins_with("aluno-") or id.begins_with("cidade-") \
		or id in ["sansy", "gabriel", "leba", "duelista-patio"]


static func crianca(id: String) -> bool:
	return id.begins_with("aluno-") or id in ["sansy", "gabriel", "leba"]


## O mesmo "hash" de texto do Flutter (NpcDailyLife.hash).
static func hash_texto(s: String) -> int:
	var a := 17
	for i in s.length():
		a = (a * 31 + s.unicode_at(i)) & 0x7fffffff
	return a


# Cada quarto da cidade recebe no máximo duas crianças (NpcHousing).
func _distribuir_quartos(quartos: int) -> void:
	var conta := {}
	var criancas := lista.filter(func(n): return crianca(n.id))
	for i in criancas.size():
		var quarto := -1
		var preferido := i % mini(6, quartos) if quartos > 0 else -1
		if preferido >= 0 and conta.get(preferido, 0) < 2:
			quarto = preferido
		else:
			for q in quartos:
				if conta.get(q, 0) < 2:
					quarto = q
					break
		if quarto < 0:
			_sem_quarto.append(criancas[i])
			continue
		var cama: int = conta.get(quarto, 0)
		_camas[criancas[i].id] = {"casa": quarto, "cama": cama}
		conta[quarto] = cama + 1


func cama_de(id: String):
	return _camas.get(id)


func casa_de(n: Dictionary):
	if crianca(n.id):
		var c = _camas.get(n.id)
		return c.casa if c != null else null
	if n.id.begins_with("cidade-"):
		return int(n.id.substr(7))
	if n.id == "duelista-patio":
		return 2
	return null


static func compromisso(area: String, ponto: Vector2, atividade: String,
		casa = null, escondido := false, grupo := "", direcao = null) -> Dictionary:
	return {"area": area, "ponto": ponto, "atividade": atividade, "casa": casa,
		"escondido": escondido, "grupo": grupo, "direcao": direcao}


## Igual a NpcAppointment.key: muda quando o morador precisa ir a outro lugar.
static func chave(c: Dictionary) -> String:
	return "%s:%s:%s:%s" % [c.area, "null" if c.casa == null else str(c.casa),
		c.atividade, c.grupo]


func ordem(dia: int, fase: String) -> Array:
	var k := "%d:%s" % [dia, fase]
	if _ordens.has(k):
		return _ordens[k]
	var base: Array = lista.map(func(n): return n.id)
	AleatorioDart.embaralhar(base, AleatorioDart.new(hash_texto(fase)))
	var desvio := (dia * 7) % base.size()
	var girada := []
	for i in base.size():
		girada.append(base[(i + desvio) % base.size()])
	var tamanho := ceili(base.size() / (3.0 if fase == "evening" else 6.0))
	var resultado := []
	var inicio := 0
	while inicio < girada.size():
		var grupo := girada.slice(inicio, mini(inicio + tamanho, girada.size()))
		AleatorioDart.embaralhar(grupo,
			AleatorioDart.new(dia * 104729 + hash_texto(fase) + inicio))
		resultado.append_array(grupo)
		inicio += tamanho
	if _ordens.size() > 40:
		_ordens.erase(_ordens.keys()[0])
	_ordens[k] = resultado
	return resultado


func anfitriao(dia: int) -> int:
	return _anfitrioes[dia % _anfitrioes.size()]


func casa(n: Dictionary, atividade: String) -> Dictionary:
	var c = casa_de(n)
	if c == null:
		var i := _sem_quarto.find(n)
		var p: Vector2 = pontos_sem_quarto[i % pontos_sem_quarto.size()]
		return compromisso("city", p,
			"resting" if atividade in ["sleeping", "waking", "returning"] else atividade,
			null, false, "housing-pending")
	var cama = _camas.get(n.id)
	if atividade == "sleeping":
		var ponto: Vector2 = camas[cama.cama] if cama != null \
			else camas[1 if n.id == "duelista-patio" else 0]
		return compromisso("cityBedroom" if cama != null else "cityResidentsRoom",
			ponto, atividade, c)
	var lugar := 0
	if cama != null:
		lugar = cama.cama + 1
	elif n.id == "duelista-patio":
		lugar = 3
	return compromisso("cityHouse", LUGARES_EM_CASA[lugar % LUGARES_EM_CASA.size()],
		atividade, c)


func _tamanhos_dos_grupos(k: String, quantos: int) -> Array:
	if _tamanhos.has(k):
		return _tamanhos[k]
	var sorteio := AleatorioDart.new(hash_texto(k))
	var resultado := []
	var resta := quantos
	while resta > 0:
		var t: int = resta if resta <= 3 else (2 if resta == 4 else 2 + int(sorteio.inteiro(2)))
		resultado.append(t)
		resta -= t
	if _tamanhos.size() > 40:
		_tamanhos.erase(_tamanhos.keys()[0])
	_tamanhos[k] = resultado
	return resultado


func _lugar_no_grupo(dia: int, local: String, quantos: int, posicao: int) -> Vector2i:
	var t := _tamanhos_dos_grupos("%d:%s:%d" % [dia, local, quantos], quantos)
	var grupo := 0
	var lugar := posicao
	while grupo < t.size() - 1 and lugar >= t[grupo]:
		lugar -= t[grupo]
		grupo += 1
	return Vector2i(grupo, lugar)


func _encontro(dia: int, local: String, area: String, atividade: String,
		posicao: int, quantos: int, centros: Array, visita := false,
		desvio_anfitriao := 0) -> Dictionary:
	var g := _lugar_no_grupo(dia, local, quantos, posicao)
	var desvio := Vector2(-18, 0) if g.y == 0 else (Vector2(18, 0) if g.y == 1 else Vector2(0, 26))
	return compromisso(area, centros[g.x % centros.size()] + desvio, atividade,
		_anfitrioes[(dia + desvio_anfitriao + g.x) % _anfitrioes.size()] if visita else null,
		false, "%s:%d" % [local, g.x])


# Só o primeiro grupo vai ao passeio; os outros se visitam em casas separadas.
func _passeio(dia: int, local: String, area: String, atividade: String,
		posicao: int, quantos: int, centro: Vector2, desvio_anfitriao: int) -> Dictionary:
	var g := _lugar_no_grupo(dia, local, quantos, posicao)
	var primeiro := g.x == 0
	return _encontro(dia, local, area if primeiro else "cityHouse",
		atividade if primeiro else "visiting", posicao, quantos,
		[centro if primeiro else SALA_DE_VISITA], not primeiro, desvio_anfitriao)


func _encontro_no_bosque(dia: int, fase: String) -> Vector2:
	return MEETINGS_DO_BOSQUE[(dia + hash_texto(fase)) % MEETINGS_DO_BOSQUE.size()]


func _partida(dia: int, local: String, area: String, posicao: int, quantos: int,
		centros: Array, casa_da_partida = null) -> Dictionary:
	var g := _lugar_no_grupo(dia, local, quantos, posicao)
	var centro: Vector2 = centros[g.x % centros.size()]
	var plateia_de_cima := area == "school" and centro.y == 374
	# Dois jogam, um de frente para o outro; o terceiro só assiste.
	var desvio := Vector2(-24, 0) if g.y == 0 else (Vector2(24, 0) if g.y == 1 \
		else Vector2(0, -32 if plateia_de_cima else 32))
	var direcao := 2 if g.y == 0 else (1 if g.y == 1 else (0 if plateia_de_cima else 3))
	return compromisso(area, centro + desvio, "cards" if g.y < 2 else "watching",
		casa_da_partida, false, "%s:%d" % [local, g.x], direcao)


func _plano_da_noite(dia: int) -> Dictionary:
	if _planos_da_noite.has(dia):
		return _planos_da_noite[dia]
	var membros: Array = ordem(dia, "evening").duplicate()
	var t := _tamanhos_dos_grupos("%d:night:%d" % [dia, membros.size()], membros.size())
	var primeiro_em_casa := 0
	for i in mini(5, t.size()):
		primeiro_em_casa += t[i]
	var dono := ""
	for n in lista:
		if casa_de(n) == anfitriao(dia):
			dono = n.id
			break
	var lugar_do_dono := membros.find(dono)
	if primeiro_em_casa < membros.size() and lugar_do_dono >= 0:
		var convidado = membros[primeiro_em_casa]
		membros[primeiro_em_casa] = membros[lugar_do_dono]
		membros[lugar_do_dono] = convidado
	var resultado := {}
	var inicio := 0
	for grupo in t.size():
		var cidade := grupo < 4
		var bosque := grupo == 4
		var casa_do_grupo = _anfitrioes[(dia + grupo - 5) % _anfitrioes.size()] if grupo >= 5 else null
		var centro := SALA_DE_VISITA
		var local := "amigos-%s" % str(casa_do_grupo)
		var area := "cityHouse"
		if cidade:
			centro = encontros_da_cidade[grupo if grupo < 2 \
				else 2 + (dia * 2 + grupo - 2) % encontros_dos_jardins.size()]
			local = "fonte-%d" % grupo
			area = "city"
		elif bosque:
			centro = _encontro_no_bosque(dia, "evening")
			local = "bosque-%d" % (grupo - 4)
			area = "westernGrove"
		for lugar in t[grupo]:
			resultado[membros[inicio + lugar]] = _partida(dia, local, area, lugar,
				t[grupo], [centro], casa_do_grupo)
		inicio += t[grupo]
	if _planos_da_noite.size() > 8:
		_planos_da_noite.erase(_planos_da_noite.keys()[0])
	_planos_da_noite[dia] = resultado
	return resultado


## Onde o morador deve estar agora. minutos = minutos totais do relógio.
func onde(n: Dictionary, minutos: float, lagoa_aberta := true) -> Dictionary:
	var h := fmod(minutos, 1440.0) / 60.0
	var dia := int(floor(minutos / 1440.0)) + 1
	var fim_de_semana := (dia - 1) % 7 + 1 >= 6
	if h < 8 or h >= 22:
		return casa(n, "sleeping")
	if h < 8.15:
		return casa(n, "waking")
	if h >= 13 and h < 14:
		return casa(n, "lunch")
	if h >= 18 and h < 19:
		return casa(n, "dinner")
	if h >= 21 + 40 / 60.0:
		return casa(n, "returning")
	if not fim_de_semana and h < 12:
		return compromisso("school", porta_da_escola, "studying", null, true)
	if h >= 19:
		return _plano_da_noite(dia)[n.id]
	var total := lista.size()
	if not fim_de_semana and h < 13:
		return _partida(dia, "recreio", "school", ordem(dia, "recess").find(n.id),
			total, encontros_da_escola)
	var fase := "morning" if h < 13 else "afternoon"
	var por_grupo := ceili(total / 6.0)
	var posicao := ordem(dia, fase).find(n.id)
	var papel := posicao / por_grupo
	var lugar := posicao % por_grupo
	var quantos := mini(por_grupo, total - papel * por_grupo)
	match papel:
		0:
			return _partida(dia, "patio", "city" if fim_de_semana else "school", lugar,
				mini(por_grupo, total),
				encontros_da_cidade if fim_de_semana else encontros_da_escola)
		1:
			return _encontro(dia, fase + "-corrida", "city", "jogging", lugar, quantos,
				[Vector2(240, 688), Vector2(480, 688)])
		2:
			return _passeio(dia, fase + "-passeio", "westernGrove", "forest", lugar,
				quantos, _encontro_no_bosque(dia, fase), 6)
		3:
			return _passeio(dia, fase + "-quadra", "route", "football", lugar, quantos,
				centro_da_quadra, 8)
	if papel == 4 and lagoa_aberta:
		return _encontro(dia, fase + "-lagoa", "lakeside", "lagoon", lugar, quantos,
			[Vector2(128, 268), Vector2(300, 268)])
	return _encontro(dia, "%s-visita-%d" % [fase, papel], "cityHouse", "visiting",
		lugar, quantos, [SALA_DE_VISITA], true, 2 + papel * 2)
