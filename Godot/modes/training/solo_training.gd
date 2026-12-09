extends "res://modes/training/solo_battle_base.gd"

const FLOATING_DAMAGE = preload("res://combat/shared/floating_damage.gd")

const ARENA := Rect2(48, 80, 864, 286)

const NEW_HUD = preload("res://ui/hud/creature_summary_hud.gd")
const HEALTH_BAR = preload("res://ui/hud/creature_health_bar.gd")
var new_hud: CanvasLayer
var player_bar: Node2D
var previous_energy: float
var hit_tween: Tween
var hit_started := -1
const HIT_DURATION := 0.30

func _ready() -> void:
	var navigation := preload("res://core/back_navigation.gd").new()
	navigation.destination = "res://ui/menus/solo_selection.tscn"
	add_child(navigation)
	super._ready()
	var touch := PlayerSession.is_touch_device()
	# Camera only: preserve world coordinates and local attack ranges.
	for child in fighter.get_children():
		if child is Camera2D:
			child.enabled = false
	var camera := Camera2D.new()
	var factor := 0.50 if touch else 0.72
	camera.zoom = Vector2.ONE * factor
	var screen_origin := Vector2(480.0 * (1.0 - factor), 170.0 if touch else 185.0)
	camera.position = (Vector2(480, 270) - screen_origin) / factor
	add_child(camera)
	camera.make_current()
	var root := hud.get_child(0)
	root.get_child(0).hide()
	if touch:
		for child in root.get_children():
			child.hide()
		var overlay := CanvasLayer.new()
		overlay.layer = 11
		add_child(overlay)
		var controls := preload("res://ui/controls/mobile_controls.gd").new()
		controls.hud = hud
		overlay.add_child(controls)
	new_hud = NEW_HUD.new()
	add_child(new_hud)
	new_hud.set_creature(PlayerSession.selected_creature)
	new_hud.update_energy(fighter.energy, fighter.max_energy)
	player_bar = HEALTH_BAR.new()
	fighter.add_child(player_bar)
	player_bar.z_index = 20
	player_bar.offset = Vector2(0, -110)
	player_bar.configure(PlayerSession.player_name, true)
	player_bar.update_energy(fighter.energy, fighter.max_energy)
	previous_energy = fighter.energy
	fighter.energy_changed.connect(_energy_changed)
	info.position = Vector2(400, 12)
	info.size = Vector2(420, 55)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 16)

func _energy_changed(current: float, maximum: float) -> void:
	new_hud.update_energy(current, maximum)
	new_hud.update_mugic(hud.mugic_count)
	player_bar.update_energy(current, maximum)
	if current < previous_energy:
		FLOATING_DAMAGE.show_damage(fighter, previous_energy - current, Vector2(0, -128 - fighter.height))
		if hit_tween != null and hit_tween.is_valid():
			hit_tween.kill()
		hit_started = Time.get_ticks_msec()
		var sprite := fighter._sprite
		sprite.self_modulate = Color(1.0, 0.18, 0.18)
		sprite.rotation = -0.12 if fighter._face_left else 0.12
		hit_tween = create_tween().bind_node(sprite).set_parallel(true)
		hit_tween.tween_property(sprite, "self_modulate", Color.WHITE, HIT_DURATION)
		hit_tween.tween_property(sprite, "rotation", 0.0, HIT_DURATION)
	previous_energy = current

func _is_frafdo() -> bool:
	return PlayerSession.selected_creature == "FRAFDO"

func _process(_delta: float) -> void:
	info.text = "TREINO | %s" % PlayerSession.selected_creature
	player_bar.offset = Vector2(0, -110 - fighter.height)
	player_bar.queue_redraw()
	if hit_started >= 0:
		var age := float(Time.get_ticks_msec() - hit_started) / 1000.0
		if age >= HIT_DURATION:
			hit_started = -1
		elif _is_frafdo() and not fighter._dead:
			fighter._sprite.frame = 24 + mini(int(age * 12.0), 2)
			fighter._sprite.flip_h = fighter._face_left

func _physics_process(_delta: float) -> void:
	# Bound the existing controller without changing its combat code.
	fighter.position = fighter.position.clamp(ARENA.position + Vector2(24, 30), ARENA.end - Vector2(24, 16))

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color(0.07, 0.09, 0.12))
	draw_rect(ARENA, Color(0.18, 0.24, 0.23))
	for x in range(64, 912, 32):
		draw_line(Vector2(x, 80), Vector2(x, 366), Color(1, 1, 1, 0.06))
	for y in range(96, 366, 32):
		draw_line(Vector2(48, y), Vector2(912, y), Color(1, 1, 1, 0.06))
	draw_rect(ARENA, Color(0.50, 0.65, 0.56), false, 3.0)

func _back() -> void:
	get_tree().change_scene_to_file("res://ui/menus/solo_selection.tscn")

