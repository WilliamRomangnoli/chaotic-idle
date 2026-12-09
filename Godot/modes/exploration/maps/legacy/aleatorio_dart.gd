class_name ExploreAleatorioDart
## Cópia exata do sorteio do Dart quando o jogo roda no navegador
## (dart:math Random, versão JavaScript). Com a mesma semente, ele dá os
## mesmos números que o jogo Flutter publicado. As rotinas dos moradores
## dependem disso para serem iguais nas duas versões.

const MASCARA := 0xFFFFFFFF

var _lo := 0
var _hi := 0


func _init(semente: int) -> void:
	var vazio := -1 if semente < 0 else 0
	while true:
		var low := semente & MASCARA
		semente = (semente - low) / 0x100000000
		var high := semente & MASCARA
		semente = (semente - high) / 0x100000000
		# Função de mistura de Thomas Wang (64 bits em duas metades).
		var tl := (low << 21) & MASCARA
		var th := ((high << 21) | (low >> 11)) & MASCARA
		tl = ((~low) & MASCARA) + tl
		low = tl & MASCARA
		high = ((~high) + th + ((tl - low) / 0x100000000)) & MASCARA
		th = high >> 24
		tl = ((low >> 24) | (high << 8)) & MASCARA
		low ^= tl
		high ^= th
		tl = low * 265
		low = tl & MASCARA
		high = (high * 265 + (tl - low) / 0x100000000) & MASCARA
		th = high >> 14
		tl = ((low >> 14) | (high << 18)) & MASCARA
		low ^= tl
		high ^= th
		tl = low * 21
		low = tl & MASCARA
		high = (high * 21 + (tl - low) / 0x100000000) & MASCARA
		th = high >> 28
		tl = ((low >> 28) | (high << 4)) & MASCARA
		low ^= tl
		high ^= th
		tl = (low << 31) & MASCARA
		th = ((high << 31) | (low >> 1)) & MASCARA
		tl += low
		low = tl & MASCARA
		high = (high + th + (tl - low) / 0x100000000) & MASCARA
		tl = _lo * 1037
		_lo = tl & MASCARA
		_hi = (_hi * 1037 + (tl - _lo) / 0x100000000) & MASCARA
		_lo ^= low
		_hi ^= high
		if semente == vazio:
			break
	if _hi == 0 and _lo == 0:
		_lo = 0x5A17
	for i in 4:
		_proximo()


# estado = 0xFFFFDA61 * lo + hi, sem estourar os 64 bits do GDScript.
func _proximo() -> void:
	var parte_baixa := 0xDA61 * _lo
	var parte_alta := 0xFFFF * _lo
	var t := parte_baixa + _hi + ((parte_alta & 0xFFFF) << 16)
	_lo = t & MASCARA
	_hi = ((parte_alta >> 16) + (t >> 32)) & MASCARA


func inteiro(maximo: int) -> int:
	if maximo & (maximo - 1) == 0:
		_proximo()
		return _lo & (maximo - 1)
	var r := 0
	var resultado := 0
	while true:
		_proximo()
		r = _lo
		resultado = r % maximo
		if r - resultado + maximo < 0x100000000:
			break
	return resultado


func decimal() -> float:
	_proximo()
	var a := _lo & ((1 << 26) - 1)
	_proximo()
	var b := _lo & ((1 << 27) - 1)
	return (a * 134217728.0 + b) / 9007199254740992.0


## Embaralha como List.shuffle do Dart.
static func embaralhar(lista: Array, sorteio: ExploreAleatorioDart) -> void:
	var n := lista.size()
	while n > 1:
		var pos: int = int(sorteio.inteiro(n))
		n -= 1
		var t = lista[n]
		lista[n] = lista[pos]
		lista[pos] = t


func booleano() -> bool:
	_proximo()
	return (_lo & 1) == 0


## Nomes usados pelo motor de batalha (iguais aos do Dart).
func next_int(maximo: int) -> int:
	return inteiro(maximo)


func shuffle(lista: Array) -> void:
	embaralhar(lista, self)


## List.sort do Dart para listas pequenas (ordenação por inserção, estável).
## comparar(a, b) devolve negativo, zero ou positivo, como o compareTo.
static func ordenar(lista: Array, comparar: Callable) -> void:
	for i in range(1, lista.size()):
		var el = lista[i]
		var j := i
		while j > 0 and comparar.call(lista[j - 1], el) > 0:
			lista[j] = lista[j - 1]
			j -= 1
		lista[j] = el


## compareTo do Dart para números.
static func cmp(a, b) -> int:
	return -1 if a < b else (1 if a > b else 0)
