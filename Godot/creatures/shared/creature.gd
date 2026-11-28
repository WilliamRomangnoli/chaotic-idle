class_name Creature
extends Node2D
## Criatura básica: movimentação, energia e status.
## Os valores de dano/elementos são placeholders para balancear depois.

signal died(creature: Creature)

enum Element { FIRE, AIR, EARTH, WATER }

const ELEMENT_COLORS := {
	Element.FIRE: Color(0.9, 0.3, 0.2),
	Element.AIR: Color(0.8, 0.85, 0.95),
	Element.EARTH: Color(0.55, 0.38, 0.2),
	Element.WATER: Color(0.2, 0.5, 0.9),
}
const TEAM_COLORS := [Color(0.3, 0.8, 1.0), Color(1.0, 0.5, 0.3)]
# Vantagem elemental (placeholder): chave causa +50% de dano no valor.
const ADVANTAGE := {
	Element.FIRE: Element.AIR,
	Element.AIR: Element.EARTH,
	Element.EARTH: Element.WATER,
	Element.WATER: Element.FIRE,
}

var creature_name := "Criatura"
var team := 0
var element: Element = Element.FIRE
var max_hp := 100.0
var hp := 100.0
var max_energy := 30.0
var energy := 30.0
var energy_regen := 2.0
var attack_power := 12.0
var attack_cost := 5.0
var attack_range := 60.0
var attack_cooldown := 1.0
var move_speed := 80.0
var alive := true

var statuses := {}  # nome -> {"time": float, "power": float}
var _cooldown_timer := 0.0


func setup(data: Dictionary, team_id: int) -> void:
	team = team_id
	creature_name = data.get("name", creature_name)
	element = data.get("element", element)
	max_hp = data.get("hp", max_hp)
	hp = max_hp
	max_energy = data.get("energy", max_energy)
	energy = max_energy
	attack_power = data.get("attack", attack_power)
	move_speed = data.get("speed", move_speed)


func tick(delta: float, enemies: Array) -> void:
	if not alive:
		return
	_update_statuses(delta)
	energy = minf(max_energy, energy + energy_regen * delta)
	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)

	if not has_status("stun"):
		var target := _closest(enemies)
		if target != null:
			var dist := global_position.distance_to(target.global_position)
			if dist > attack_range:
				global_position += (target.global_position - global_position).normalized() * _current_speed() * delta
			elif _cooldown_timer <= 0.0 and energy >= attack_cost:
				_attack(target)
	queue_redraw()


func take_damage(amount: float) -> void:
	if not alive:
		return
	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		alive = false
		died.emit(self)
		modulate = Color(1, 1, 1, 0.25)
	queue_redraw()


func apply_status(status_name: String, time: float, power: float = 0.0) -> void:
	statuses[status_name] = {"time": time, "power": power}


func has_status(status_name: String) -> bool:
	return statuses.has(status_name)


func _current_speed() -> float:
	var s := move_speed
	if has_status("slow"):
		s *= 0.5
	if has_status("haste"):
		s *= 1.5
	return s


func _update_statuses(delta: float) -> void:
	var expired: Array = []
	for key in statuses:
		var st: Dictionary = statuses[key]
		st["time"] -= delta
		if key == "burn":
			take_damage(st["power"] * delta)
		if st["time"] <= 0.0:
			expired.append(key)
	for key in expired:
		statuses.erase(key)


func _closest(enemies: Array) -> Creature:
	var best: Creature = null
	var best_d := INF
	for e in enemies:
		if not e.alive:
			continue
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _attack(t: Creature) -> void:
	energy -= attack_cost
	_cooldown_timer = attack_cooldown
	var mult := 1.5 if ADVANTAGE[element] == t.element else 1.0
	t.take_damage(attack_power * mult)
	if randf() < 0.3:
		match element:
			Element.FIRE: t.apply_status("burn", 3.0, 4.0)
			Element.WATER: t.apply_status("slow", 3.0)
			Element.EARTH: t.apply_status("stun", 1.0)
			Element.AIR: apply_status("haste", 3.0)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 16.0, ELEMENT_COLORS[element])
	draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 24, TEAM_COLORS[team], 2.5)
	# barra de vida
	draw_rect(Rect2(-20, -30, 40, 5), Color(0.15, 0.15, 0.15))
	draw_rect(Rect2(-20, -30, 40.0 * hp / max_hp, 5), Color(0.3, 0.9, 0.3))
	# barra de energia
	draw_rect(Rect2(-20, -23, 40, 4), Color(0.15, 0.15, 0.15))
	draw_rect(Rect2(-20, -23, 40.0 * energy / max_energy, 4), Color(0.95, 0.85, 0.25))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-30, -38), creature_name, HORIZONTAL_ALIGNMENT_CENTER, 60, 12)
	if not statuses.is_empty():
		var txt := ", ".join(PackedStringArray(statuses.keys()))
		draw_string(font, Vector2(-30, 32), txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 10, Color(1, 1, 0.6))
