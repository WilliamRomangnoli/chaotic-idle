extends Node2D
## Campo de batalha: gera dois times e roda o combate automático.

const E := Creature.Element

var creatures: Array = []
var finished := false
var label: Label


func _ready() -> void:
	label = Label.new()
	label.position = Vector2(10, 10)
	label.text = "R: reiniciar | 1/2/3: velocidade"
	add_child(label)

	_spawn_team(0, 150.0, [
		{"name": "Maxxor", "element": E.EARTH, "hp": 120.0, "attack": 14.0, "speed": 70.0},
		{"name": "Tangath", "element": E.FIRE, "hp": 100.0, "attack": 16.0, "speed": 80.0},
		{"name": "Aszil", "element": E.AIR, "hp": 90.0, "attack": 12.0, "speed": 95.0},
	])
	_spawn_team(1, 810.0, [
		{"name": "Chaar", "element": E.FIRE, "hp": 110.0, "attack": 15.0, "speed": 75.0},
		{"name": "Intress", "element": E.WATER, "hp": 100.0, "attack": 13.0, "speed": 85.0},
		{"name": "Takinom", "element": E.EARTH, "hp": 130.0, "attack": 11.0, "speed": 65.0},
	])


func _spawn_team(team: int, x: float, list: Array) -> void:
	for i in list.size():
		var c := Creature.new()
		c.setup(list[i], team)
		c.position = Vector2(x, 130.0 + i * 140.0)
		add_child(c)
		creatures.append(c)


func _process(delta: float) -> void:
	if finished:
		return
	var team0 := creatures.filter(func(c): return c.alive and c.team == 0)
	var team1 := creatures.filter(func(c): return c.alive and c.team == 1)
	if team0.is_empty() or team1.is_empty():
		finished = true
		label.text = "Time %d venceu! (R reinicia)" % (1 if team1.is_empty() else 2)
		return
	for c in team0:
		c.tick(delta, team1)
	for c in team1:
		c.tick(delta, team0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_R: get_tree().reload_current_scene()
			KEY_1: Engine.time_scale = 1.0
			KEY_2: Engine.time_scale = 2.0
			KEY_3: Engine.time_scale = 4.0
