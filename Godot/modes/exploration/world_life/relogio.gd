class_name Relogio
## Relógio do jogo, igual ao do Flutter (lib/game/world_clock.dart).
##
## O dia do jogo dura 48 minutos de verdade e é calculado pela hora real
## (UTC). Por isso o Flutter e o Godot mostram sempre a mesma hora.

const INICIO_UNIX := 1793577600.0  # 2 de novembro de 2026, 00:00 UTC
const DIAS := ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"]

## Só para testes: adianta o relógio (em segundos de verdade).
static var adiantar_segundos := 0.0


static func minutos_totais() -> float:
	var decorrido_ms := (Time.get_unix_time_from_system() + adiantar_segundos - INICIO_UNIX) * 1000.0
	return decorrido_ms / 2000.0 + 8 * 60


static func hora() -> float:
	return fmod(minutos_totais(), 1440.0) / 60.0


static func dia() -> int:
	return int(floor(minutos_totais() / 1440.0)) + 1


static func dia_da_semana() -> int:
	return (dia() - 1) % 7 + 1


static func fim_de_semana() -> bool:
	return dia_da_semana() >= 6


static func texto() -> String:
	var minuto := int(floor(fmod(minutos_totais(), 1440.0)))
	return "%s · %02d:%02d" % [DIAS[dia_da_semana() - 1], minuto / 60, minuto % 60]


static func periodo() -> String:
	var h := hora()
	if h >= 5 and h < 7:
		return "Amanhecer"
	if h >= 7 and h < 17:
		return "Dia"
	if h >= 17 and h < 19:
		return "Entardecer"
	return "Noite"


static func escuridao() -> float:
	var h := hora()
	if h < 5 or h >= 19:
		return 1.0
	if h < 7:
		return (7.0 - h) / 2.0
	if h >= 17:
		return (h - 17.0) / 2.0
	return 0.0


## Cor por cima da tela. Dentro de casa escurece bem menos.
static func tom(dentro_de_casa: bool) -> Color:
	return Color("142243", escuridao() * (0.08 if dentro_de_casa else 0.36))
