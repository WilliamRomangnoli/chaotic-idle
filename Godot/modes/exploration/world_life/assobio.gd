class_name Assobio
extends Node2D
## Pistas do morador que perdeu o pacote na Rota 01 (lib/game/tree_ambience.dart
## e web/forest_audio.js): um assobio de duas notas que fica mais alto e mais
## de um lado conforme você chega perto, e frases soltas quando está bem perto.

const VOZ := Vector2(480, 1318)  # ForestRoute.lostPackVoice
const RAIO_DE_OUVIR := 300.0
const RAIO_DAS_FRASES := 110.0
const FRASES := [
	"Onde será que eu coloquei…",
	"Eu tinha certeza de que estava comigo…",
	"Preciso encontrar aquele pacote…",
]
const TAXA := 22050

var _assobio_em := 1.5
var _frase_em := 4.0
var _frase_tempo := 0.0
var _frase := -1
var _tocador: AudioStreamPlayer
var _texto: Label
var _ouvia := false


func _ready() -> void:
	_tocador = AudioStreamPlayer.new()
	add_child(_tocador)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 9)
	_texto.add_theme_color_override("font_shadow_color", Color("182c20"))
	_texto.add_theme_constant_override("shadow_outline_size", 3)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size.x = 156
	_texto.size.x = 156
	_texto.position = VOZ + Vector2(-78, -56)
	_texto.visible = false
	_texto.z_index = 50
	var fonte := FontVariation.new()
	fonte.base_font = ThemeDB.fallback_font
	fonte.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	_texto.add_theme_font_override("font", fonte)
	add_child(_texto)


static func volume(distancia: float) -> float:
	var perto := clampf(1.0 - distancia / RAIO_DE_OUVIR, 0, 1)
	return 0.055 * perto * perto


func reiniciar() -> void:
	_assobio_em = 1.5
	_frase_em = 4.0
	_frase_tempo = 0.0
	_frase = -1


## Chamado a cada quadro com a posição dos pés do jogador.
func atualizar(dt: float, ativo: bool, jogador: Vector2) -> void:
	var distancia := jogador.distance_to(VOZ)
	var ouve := ativo and distancia < RAIO_DE_OUVIR
	if _ouvia and not ouve:
		_tocador.stop()
	_ouvia = ouve
	if not ouve:
		reiniciar()
		_texto.visible = false
		return
	_assobio_em -= dt
	if _assobio_em <= 0:
		_assobiar(volume(distancia), clampf((VOZ.x - jogador.x) / 220.0, -0.7, 0.7))
		_assobio_em = 11.0
	if distancia > RAIO_DAS_FRASES:
		_frase_tempo = 0
		_frase_em = 4.0
	else:
		_frase_tempo = clampf(_frase_tempo - dt, 0, 4)
		_frase_em -= dt
		if _frase_em <= 0:
			_frase = (_frase + 1) % FRASES.size()
			_frase_tempo = 3.5
			_frase_em = 15.0
	_texto.visible = _frase_tempo > 0
	if _texto.visible:
		_texto.text = FRASES[_frase]
		_texto.add_theme_color_override("font_color",
			Color(240 / 255.0, 235 / 255.0, 208 / 255.0, clampf(_frase_tempo / 0.6, 0, 1)))


## Duas notas senoidais curtas, deslizando, como no forest_audio.js.
func _assobiar(vol: float, lado: float) -> void:
	if vol <= 0:
		return
	var total := int(TAXA * (0.36 + 0.34))
	var dados := PackedByteArray()
	dados.resize(total * 4)
	var esquerda := sqrt((1.0 - lado) / 2.0) * sqrt(2.0)
	var direita := sqrt((1.0 + lado) / 2.0) * sqrt(2.0)
	var pico := minf(0.055, vol)
	var fases := [0.0, 0.0]
	for i in total:
		var t := float(i) / TAXA
		var s := 0.0
		for n in 2:
			var u: float = t - n * 0.36
			if u < 0 or u > 0.34:
				continue
			var de: float = 1170.0 if n == 1 else 1030.0
			var para: float = 1110.0 if n == 1 else 1180.0
			var f: float = de + (para - de) * clampf(u / 0.28, 0, 1)
			fases[n] += TAU * f / TAXA
			var g: float
			if u < 0.065:
				g = pico * u / 0.065
			else:
				g = pico * pow(0.0001 / pico, clampf((u - 0.065) / (0.32 - 0.065), 0, 1))
			s += sin(fases[n]) * g
		dados.encode_s16(i * 4, int(clampf(s * esquerda, -1, 1) * 32767))
		dados.encode_s16(i * 4 + 2, int(clampf(s * direita, -1, 1) * 32767))
	var som := AudioStreamWAV.new()
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = TAXA
	som.stereo = true
	som.data = dados
	_tocador.stream = som
	_tocador.play()
