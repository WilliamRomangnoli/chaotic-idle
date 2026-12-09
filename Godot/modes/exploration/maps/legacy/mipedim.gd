class_name ExploreMundoMipedim
## O Oásis Mipedim (Deserto Mipedian), copiado de lib/perim/mipedian_world.dart.
##
## O mapa tem 32 x 18 pedaços de 512 unidades. Os objetos de cada pedaço são
## sorteados com a mesma semente do Flutter (ExploreAleatorioDart), então ficam nos
## mesmos lugares nas duas versões.

const ID := "pdf-p25-c05"
const PEDACO := 512.0
const COLUNAS := 32
const LINHAS := 18
const LARGURA := COLUNAS * PEDACO
const ALTURA := LINHAS * PEDACO
const DUNAS := Rect2(3456, 3584, LARGURA - 3456, ALTURA - 3584)
const AREIAS_ABERTAS := Rect2(5000, 4500, 5000, 3200)
const CHEGADA := Vector2(3270, 3260)
const OASIS_INICIO := Vector2(2700, 3300)
const OASIS_FIM := Vector2(4700, 2400)
const TRAVESSIA_T := 0.24
const TITULO := "PERIM · DESERTO MIPEDIAN"

static var direcao_do_rio: Vector2 = (OASIS_FIM - OASIS_INICIO).normalized()
static var normal_do_rio: Vector2 = Vector2(-direcao_do_rio.y, direcao_do_rio.x)
static var centro_da_travessia: Vector2 = OASIS_INICIO + (OASIS_FIM - OASIS_INICIO) * TRAVESSIA_T
static var inicio_da_travessia: Vector2 = centro_da_travessia + normal_do_rio * 175
static var fim_da_travessia: Vector2 = centro_da_travessia + normal_do_rio * 410
static var pedras_do_rio: Array = [
	centro_da_travessia + normal_do_rio * 238,
	centro_da_travessia + normal_do_rio * 250 + direcao_do_rio * 35,
	centro_da_travessia + normal_do_rio * 284 + direcao_do_rio * 5,
]
static var marcos: Array = [
	{"id": "chegada", "nome": "Marco das Areias", "ponto": centro_da_travessia - normal_do_rio * 65,
		"texto": "A pedra ainda guarda o calor do sol. Um símbolo mipediano aponta para a água."},
	{"id": "portico", "nome": "Pórtico Soterrado", "ponto": Vector2(3740, 3500),
		"texto": "O vento passa pelo arco. Marcas antigas continuam sob a areia."},
	{"id": "ossos", "nome": "Vale das Costelas", "ponto": Vector2(2850, 3950),
		"texto": "Costelas enormes emergem das dunas. Há pegadas recentes entre os ossos."},
	{"id": "ruinas", "nome": "Ruínas do Oásis", "ponto": Vector2(4460, 3100),
		"texto": "As colunas estão gastas. A sombra entre as pedras oferece um bom esconderijo."},
	{"id": "mirante", "nome": "Pilares do Poente", "ponto": Vector2(4400, 3650),
		"texto": "O deserto se estende além das pedras. Este é apenas o começo de Perim."},
	{"id": "pedras", "nome": "Passagem das Pedras", "ponto": fim_da_travessia,
		"texto": "As pedras formam um caminho até a outra margem. Adiante, as dunas se abrem para um grande mar de areia."},
	{"id": "dunas-rio", "nome": "Dunas Além do Rio", "ponto": Vector2(4140, 4050),
		"texto": "O bosque ficou para trás. Você pode seguir entre as dunas e os cactos, por toda a planície."},
	{"id": "planicie", "nome": "Planície das Areias", "ponto": Vector2(6500, 5400),
		"texto": "Uma imensidão de areia livre para explorar. As cristas das dunas apontam para o horizonte."},
	{"id": "cactos", "nome": "Cactos do Horizonte", "ponto": Vector2(11200, 6500),
		"texto": "Cactos resistem ao vento nesta margem distante do deserto mipediano."},
]
static var contorno_do_bosque: PackedVector2Array = cinturao(func(t): return interno(t))
static var contorno_da_agua: PackedVector2Array = cinturao(func(t): return externo(t))
static var contorno_da_margem: PackedVector2Array = cinturao(func(t): return externo(t) + 28)

static var _pedacos := {}


static func dunas(p: Vector2) -> bool:
	return DUNAS.has_point(p)


static func distancia_ao_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	var d := b - a
	var t := clampf((p - a).dot(d) / d.length_squared(), 0.0, 1.0)
	return p.distance_to(a + d * t)


static func pedra_do_rio(i: int) -> Rect2:
	var tam := Vector2([76.0, 70.0, 78.0][i], [46.0, 50.0, 52.0][i])
	return Rect2(pedras_do_rio[i] - tam / 2.0, tam)


static func sobre_as_pedras(p: Vector2) -> bool:
	for i in pedras_do_rio.size():
		var apoio := pedra_do_rio(i).grow(-2)
		var d := p - apoio.get_center()
		var x := d.x / (apoio.size.x / 2.0)
		var y := d.y / (apoio.size.y / 2.0)
		if x * x + y * y <= 1:
			return true
	return false


static func trilha_livre(p: Vector2) -> bool:
	return distancia_ao_segmento(p, inicio_da_travessia, fim_da_travessia) < 85 \
		or distancia_ao_segmento(p, fim_da_travessia, Vector2(3800, 3900)) < 95 \
		or distancia_ao_segmento(p, Vector2(3800, 3900), Vector2(5000, 4600)) < 110


## Distância até a linha do rio e a posição (0 a 1) ao longo dele.
static func oasis(p: Vector2) -> Vector2:
	var d := OASIS_FIM - OASIS_INICIO
	var t := clampf((p - OASIS_INICIO).dot(d) / d.length_squared(), 0.0, 1.0)
	return Vector2(p.distance_to(OASIS_INICIO + d * t), t)


static func interno(t: float) -> float:
	return 218 + sin(t * PI * 4) * 18


static func externo(t: float) -> float:
	return 310 + sin(t * PI * 4) * 24


static func vau(t: float) -> bool:
	return absf(t - 0.24) < 0.027 or absf(t - 0.72) < 0.027


static func agua(p: Vector2) -> bool:
	var o := oasis(p)
	return o.x > interno(o.y) and o.x < externo(o.y)


static func agua_funda(p: Vector2) -> bool:
	var o := oasis(p)
	if sobre_as_pedras(p):
		return false
	var delta := p - centro_da_travessia
	var margem_das_pedras := absf(o.y - TRAVESSIA_T) < 0.06 and delta.dot(normal_do_rio) > 0
	return not (vau(o.y) and not margem_das_pedras) \
		and o.x > interno(o.y) + 12 and o.x < externo(o.y) - 12


static func grama(p: Vector2) -> bool:
	var o := oasis(p)
	return o.x < interno(o.y) + 2


static func raso(p: Vector2) -> bool:
	return agua(p) and not agua_funda(p) and not sobre_as_pedras(p)


static func cinturao(raio: Callable) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	var d := OASIS_FIM - OASIS_INICIO
	var angulo := atan2(d.y, d.x)
	var lado := Vector2(-sin(angulo), cos(angulo))
	for i in 37:
		var t := i / 36.0
		pontos.append(OASIS_INICIO + d * t + lado * float(raio.call(t)))
	for i in range(1, 13):
		var a := angulo + PI / 2 - i * PI / 12
		pontos.append(OASIS_FIM + Vector2(cos(a), sin(a)) * float(raio.call(1.0)))
	for i in range(36, -1, -1):
		var t := i / 36.0
		pontos.append(OASIS_INICIO + d * t - lado * float(raio.call(t)))
	for i in range(1, 13):
		var a := angulo - PI / 2 - i * PI / 12
		pontos.append(OASIS_INICIO + Vector2(cos(a), sin(a)) * float(raio.call(0.0)))
	return pontos


static func semente(x: int, y: int) -> int:
	return (_int32(x * 73856093) ^ _int32(y * 19349663) ^ 27061115) & 0x7fffffff


# O "^" do Dart no navegador trabalha com 32 bits.
static func _int32(v: int) -> int:
	v = v & 0xFFFFFFFF
	return v - 0x100000000 if v >= 0x80000000 else v


## Os objetos de um pedaço do mapa (MipedianWorld.props).
static func objetos(cx: int, cy: int) -> Array:
	var chave := Vector2i(cx, cy)
	if _pedacos.has(chave):
		return _pedacos[chave]
	var sorteio := ExploreAleatorioDart.new(semente(cx, cy))
	var resultado: Array = []
	var pedaco := Rect2(cx * PEDACO, cy * PEDACO, PEDACO, PEDACO)
	var perto := oasis(pedaco.get_center()).x < 1000
	var quantos := 58 if perto else (7 if dunas(pedaco.get_center()) else 17)
	for i in quantos:
		var p := pedaco.position + Vector2(20 + sorteio.decimal() * 472, 20 + sorteio.decimal() * 472)
		if p.distance_to(CHEGADA) < 78 or agua(p) or trilha_livre(p):
			continue
		if AREIAS_ABERTAS.has_point(p) and i > 2:
			continue
		var perto_de_marco := false
		for m in marcos:
			if p.distance_to(m.ponto) < 95:
				perto_de_marco = true
				break
		if perto_de_marco:
			continue
		var o := oasis(p)
		var verde := grama(p)
		if not verde and perto and i > 20:
			continue
		var tipo: int
		if verde:
			tipo = [6, 7, 7, 8, 8, 14][sorteio.inteiro(6)]
		elif o.x < 390:
			tipo = [6, 8, 13, 14][sorteio.inteiro(4)]
		elif dunas(p):
			tipo = [9, 9, 9, 13, 12][sorteio.inteiro(5)]
		else:
			tipo = [4, 5, 5, 9, 9, 12, 13, 13][sorteio.inteiro(8)]
		var w: float
		if verde:
			w = 72 + sorteio.decimal() * 56
		elif tipo == 4 or tipo == 5:
			w = 76 + sorteio.decimal() * 74
		else:
			w = 42 + sorteio.decimal() * 56
		var obj := ExploreObjetoDoDeserto.new("%d:%d:%d" % [cx, cy, i], tipo, p, w)
		var junto := false
		for r in resultado:
			if r.solido() and obj.solido() and r.pes.distance_to(p) < 36:
				junto = true
				break
		if junto:
			continue
		resultado.append(obj)
	var por := func(id: String, tipo: int, p: Vector2, w: float) -> void:
		if pedaco.has_point(p):
			resultado.append(ExploreObjetoDoDeserto.new(id, tipo, p, w))
	por.call("arrival-stone", 15, marcos[0].ponto, 90)
	por.call("arch", 11, marcos[1].ponto, 150)
	por.call("arch-left", 10, marcos[1].ponto + Vector2(-76, 18), 88)
	por.call("fossil", 12, marcos[2].ponto, 180)
	por.call("ruin-arch", 11, marcos[3].ponto, 160)
	por.call("ruin-column", 10, marcos[3].ponto + Vector2(-100, 15), 110)
	por.call("ruin-cover", 8, marcos[3].ponto + Vector2(75, 0), 85)
	por.call("lookout", 4, marcos[4].ponto, 180)
	por.call("lookout-rock", 5, marcos[4].ponto + Vector2(100, 25), 140)
	for p in [Vector2(3560, 3860), Vector2(3930, 3880), Vector2(4300, 4510),
			Vector2(11050, 6450), Vector2(11320, 6600), Vector2(11250, 6350)]:
		por.call("dune-cactus:%d:%d" % [int(p.x), int(p.y)], 9, p, 80)
	_pedacos[chave] = resultado
	return resultado


static func dentro_do_mapa(p: Vector2) -> bool:
	return p.x >= 32 and p.y >= 32 and p.x <= LARGURA - 32 and p.y <= ALTURA - 32


static func terreno_permite(p: Vector2) -> bool:
	if not dentro_do_mapa(p):
		return false
	for d in [Vector2.ZERO, Vector2(5, 3), Vector2(-5, 3), Vector2(0, -3)]:
		if agua_funda(p + d):
			return false
	return true


static func zona(p: Vector2) -> String:
	if sobre_as_pedras(p):
		return "Passagem das Pedras"
	for m in marcos:
		if m.ponto.distance_to(p) < 180:
			return m.nome
	var o := oasis(p)
	if o.x < interno(o.y):
		return "Bosque do Oásis"
	if o.x < externo(o.y) + 40:
		return "Travessia das Águas Claras" if vau(o.y) else "Margem do Oásis"
	if AREIAS_ABERTAS.has_point(p):
		return "Planície das Areias"
	if dunas(p):
		return "Dunas Além do Rio"
	if p.y > 3600 and p.x < 3350:
		return "Dunas das Ossadas"
	return "Mar de Dunas" if p.x > 4200 else "Areias do Poente"
