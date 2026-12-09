class_name Assentos
## Bancos e cadeiras (lib/game/world_seating.dart e seat_occupancy.dart).
##
## Cada assento tem o ponto dos pés sentado e um ponto livre no chão por onde
## se chega. Um assento ocupado (pelo jogador ou por um morador) não pode ser
## usado por outro.

## Quem está em cada assento: id do assento -> quem.
static var ocupacao := {}


static func livre_para(id: String, quem: String) -> bool:
	return not ocupacao.has(id) or ocupacao[id] == quem


static func ocupar(id: String, quem: String) -> bool:
	if not livre_para(id, quem):
		return false
	ocupacao[id] = quem
	return true


static func soltar(id: String, quem: String) -> void:
	if ocupacao.get(id) == quem:
		ocupacao.erase(id)


static func caminho_livre(de: Vector2, para: Vector2, livre: Callable) -> bool:
	var passos := clampi(ceili(de.distance_to(para) / 2.0), 1, 1000)
	for i in passos + 1:
		if not livre.call(de.lerp(para, float(i) / passos)):
			return false
	return true


## Dá para sentar daqui? (Seating.withinReach)
static func alcanca(a: Assento, p: Vector2, livre: Callable, acessivel := Callable(),
		direto := Callable()) -> bool:
	if a.adjacente:
		return a.ponto.distance_to(p) < a.raio and livre.call(p) \
			and direto.is_valid() and direto.call(a, p)
	return a.saida.distance_to(p) < a.raio and a.ponto.distance_to(p) < 96 \
		and (a.area_interacao == null or a.area_interacao.has_point(p)) \
		and livre.call(a.saida) and caminho_livre(p, a.saida, livre) \
		and (not acessivel.is_valid() or acessivel.call(a))


class Assento:
	var id: String
	var ponto: Vector2
	var saida: Vector2
	var direcao := 0
	var raio := 34.0
	var adjacente := false
	var area_interacao = null  # Rect2 ou null
	var almofada = null  # Rect2 ou null

	func _init(id_: String, ponto_: Vector2, saida_: Vector2, direcao_ := 0, raio_ := 34.0) -> void:
		id = id_
		ponto = ponto_
		saida = saida_
		direcao = direcao_
		raio = raio_

	## Onde se toca para sentar.
	func alvo() -> Rect2:
		if almofada != null:
			return almofada
		return Rect2(ponto.x - 15, ponto.y - 10 - 14, 30, 28)


## Controla o sentar e levantar de uma pessoa (Seating).
class Controle:
	var quem: String
	var perto: Assento = null
	var ativo: Assento = null
	var _candidatos: Array = []
	var _livre := Callable()
	var _acessivel := Callable()
	var _direto := Callable()
	var _volta = null
	var _aproximacao = null

	func _init(quem_: String) -> void:
		quem = quem_

	func sentado() -> bool:
		return ativo != null

	## Onde salvar a posição enquanto está sentado.
	func ponto_de_volta():
		return _volta

	func atualizar(lista: Array, p: Vector2, livre: Callable, acessivel := Callable(),
			direto := Callable()) -> void:
		if sentado():
			return
		_candidatos = lista
		_livre = livre
		_acessivel = acessivel
		_direto = direto
		var melhor: Assento = null
		var distancia := INF
		for a in lista:
			if not Assentos.livre_para(a.id, quem):
				continue
			if a.area_interacao != null and not a.area_interacao.has_point(p):
				continue
			var d: float = (a.ponto if a.adjacente else a.saida).distance_to(p)
			if Assentos.alcanca(a, p, livre, acessivel, direto) and (d < distancia
					or (d == distancia and melhor != null and a.id < melhor.id)):
				melhor = a
				distancia = d
		perto = melhor

	## Senta no assento mais perto; devolve o ponto dos pés, ou null.
	func sentar(p: Vector2):
		if not sentado() and _livre.is_valid():
			atualizar(_candidatos, p, _livre, _acessivel, _direto)
		if perto == null or sentado():
			return null
		var a := perto
		if not Assentos.alcanca(a, p, _livre, _acessivel, _direto):
			return null
		if not Assentos.ocupar(a.id, quem):
			perto = null
			return null
		_volta = p
		_aproximacao = p if a.adjacente else a.saida
		ativo = a
		return a.ponto

	## Levanta; devolve o ponto no chão, ou null se a saída estiver bloqueada.
	func levantar(livre: Callable):
		if not sentado():
			return null
		var saida: Vector2 = _aproximacao if _aproximacao != null else ativo.saida
		var opcoes := [_volta, saida]
		for d in [Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16),
				Vector2(24, 0), Vector2(-24, 0)]:
			opcoes.append(saida + d)
		for p in opcoes:
			if livre.call(p) and Assentos.caminho_livre(saida, p, livre):
				soltar_tudo()
				return p
		return null

	func soltar_tudo() -> void:
		if ativo != null:
			Assentos.soltar(ativo.id, quem)
		ativo = null
		perto = null
		_volta = null
		_aproximacao = null


## Os bancos da vila e as cadeiras e bancos da escola (TownSeats).
static func da_area(area: String) -> Array:
	match area:
		"village":
			return vila()
		"school":
			return escola()
	return []


static var _vila: Array = []
static var _escola: Array = []


static func vila() -> Array:
	if _vila.is_empty():
		_vila = [
			Assento.new("village-shop", Vector2(320, 174), Vector2(320, 196), 0, 22),
			Assento.new("village-fountain-left", Vector2(344, 289), Vector2(344, 312), 0, 22),
			Assento.new("village-fountain-right", Vector2(432, 289), Vector2(432, 312), 0, 22),
			Assento.new("village-pc-left", Vector2(104, 312), Vector2(128, 312), 2, 22),
			Assento.new("village-pc-right", Vector2(267, 272), Vector2(284, 280), 1, 22),
			Assento.new("village-pc-front", Vector2(249, 329), Vector2(249, 344), 0, 22),
		]
	return _vila


static func escola() -> Array:
	if _escola.is_empty():
		var linhas := [374.0, 440.0, 522.0, 604.0, 784.0]
		for linha in 4:
			for lado in 2:
				for cadeira in 2:
					var p := Vector2((320.0 if lado == 0 else 800.0) + (-27.0 if cadeira == 0 else 27.0), linhas[linha])
					_escola.append(Assento.new("school-table-%d-%d-%d" % [linha, lado, cadeira], p,
						p + Vector2(0, 20), 2 if cadeira == 0 else 1))
		for par in [[Vector2(176, 528), Vector2(176, 568)], [Vector2(946, 528), Vector2(946, 568)],
				[Vector2(450, 594), Vector2(450, 632)], [Vector2(674, 594), Vector2(674, 632)],
				[Vector2(326, 736), Vector2(326, 764)], [Vector2(414, 736), Vector2(414, 764)],
				[Vector2(704, 736), Vector2(704, 764)], [Vector2(792, 736), Vector2(792, 764)]]:
			_escola.append(Assento.new("school-bench-Offset(%.1f, %.1f)" % [par[0].x, par[0].y], par[0], par[1]))
	return _escola
