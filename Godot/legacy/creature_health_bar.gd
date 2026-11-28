extends Node2D
class_name CreatureHealthBar

@export var offset: Vector2 = Vector2(0, -65)
var player_name: String = ""
var energy: float = 0
var max_energy: float = 1
var is_local: bool = false

func configure(display_name: String, local_player: bool) -> void:
 player_name = display_name
 is_local = local_player
 queue_redraw()

func update_energy(current: float, maximum: float) -> void:
 energy = current
 max_energy = maxf(maximum, 1.0)
 queue_redraw()

func _draw() -> void:
 var p = offset
 var font = ThemeDB.fallback_font
 var width = font.get_string_size(player_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
 draw_string(font, p + Vector2(-width / 2, -5), player_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
 draw_rect(Rect2(p + Vector2(-35, 0), Vector2(70, 8)), Color("101418"))
 draw_rect(Rect2(p + Vector2(-33, 2), Vector2(66 * clampf(energy / max_energy, 0, 1), 4)), Color("55cf55") if is_local else Color("e64d4d"))
