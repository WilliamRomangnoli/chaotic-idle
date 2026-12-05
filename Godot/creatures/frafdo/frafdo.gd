extends CombatCreature

const FRAF_DIR := [2, 2, 0, 3, 3, 3, 1, 2]
const FRAF_ANIMS := {
	"idle": {"cols": [0, 1], "fps": 2.0, "row": 4},
	"walk": {"cols": [0, 1, 2, 3], "fps": 8.0},
	"run": {"cols": [0, 1, 2, 3], "fps": 12.0},
	"jump": {"cols": [1], "fps": 1.0},
	"fall": {"cols": [2], "fps": 1.0},
	"land": {"cols": [0], "fps": 1.0},
	"cast": {"cols": [1, 2, 3], "fps": 12.0, "row": 5, "loop": false},
	"punch": {"cols": [0, 1, 2, 3], "fps": 14.0, "row": 5, "loop": false},
	"hurt": {"cols": [0, 1, 2], "fps": 12.0, "row": 6, "loop": false},
	"dead": {"cols": [0, 1, 2, 3], "fps": 6.0, "row": 7, "loop": false}
}

func _ready() -> void:
	super._ready()
	_sprite.texture = preload("res://creatures/frafdo/frafdo_sheet.png")
	_sprite.hframes = 4
	_sprite.vframes = 8
	_sprite.frame = 16

func _update_animation(delta: float, running: bool) -> void:
	var state := "idle"
	var speed := velocity.length()
	if _dead:
		state = "dead"
	elif _punch_timer > 0.0:
		state = "punch"
	elif _cast_timer > 0.0:
		state = "cast"
	elif height > 0.0:
		state = "jump" if vz > 0.0 else "fall"
	elif _land_timer > 0.0:
		state = "land"
	elif _invuln > 0.35:
		state = "hurt"
	elif speed > 10.0:
		state = "run" if (running and speed > walk_speed + 20.0) else "walk"

	if state != _state:
		_state = state
		_anim_time = 0.0
	_anim_time += delta

	var anim: Dictionary = FRAF_ANIMS[state]
	var cols: Array = anim["cols"]
	var fps: float = anim["fps"]
	var idx := int(_anim_time * fps)
	var col: int = cols[idx % cols.size()] if anim.get("loop", true) else cols[mini(idx, cols.size() - 1)]
	var dir_idx := _direction_index()
	var fixed_pose: bool = anim.has("row")
	var row: int = anim["row"] if fixed_pose else FRAF_DIR[dir_idx]
	_sprite.frame = row * 4 + col
	if state == "cast" or state == "punch" or state == "dead":
		_sprite.flip_h = _face_left  # a pose de soco aponta para a direita
	else:
		_sprite.flip_h = false if fixed_pose else false
	_sprite.position.y = -height
	# pisca enquanto está invulnerável depois de levar dano
	_sprite.modulate = Color(1.0, 0.55, 0.55, 0.5) if (_invuln > 0.0 and int(_invuln * 20.0) % 2 == 0) else Color.WHITE
	queue_redraw()


