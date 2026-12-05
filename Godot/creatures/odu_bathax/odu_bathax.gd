extends CombatCreature
const NORMAL = preload("res://creatures/odu_bathax/odu_bathax_sheet.png")
const DASH = preload("res://creatures/odu_bathax/odu_bathax_dash.png")
const MUGIC = preload("res://creatures/odu_bathax/odu_bathax_mugic.png")
var mugic_timer := 0.0
func _ready() -> void:
 super._ready()
 _update_animation(0.0, false)
func play_mugic() -> void:
 mugic_timer = 0.85
 _state = ""
func play_hurt_visual(age: float) -> void:
 if _sprite.texture == NORMAL and not _dead:
  _sprite.frame = 24 + mini(int(age * 15.0), 4)
func _update_animation(delta: float, running: bool) -> void:
 mugic_timer = maxf(0.0,mugic_timer-delta)
 _dash_visual_timer = maxf(0.0,_dash_visual_timer-delta)
 var state := "idle"
 var frames: Array = range(8)
 var fps := 6.0
 var texture: Texture2D = NORMAL
 var columns := 8
 var rows := 5
 var offset_y := -60.0
 if _dead:
  state = "dead"; frames = range(29,35); fps = 8.0
 elif _dash_visual_timer > 0.0:
  state = "dash"; frames = range(12); fps = 33.33; texture = DASH; columns = 12; rows = 1; offset_y = -76.0
 elif mugic_timer > 0.0:
  state = "mugic"; frames = range(6); fps = 7.06; texture = MUGIC; columns = 6; rows = 1; offset_y = -86.0
 elif _punch_timer > 0.0 or _cast_timer > 0.0:
  state = "attack"; frames = range(16,24); fps = 24.0
 elif velocity.length() > 10.0:
  state = "run" if running else "walk"; frames = range(8,16); fps = 13.0 if running else 8.0
 if state != _state:
  _state = state; _anim_time = 0.0
 _anim_time += delta
 _sprite.frame = 0
 _sprite.texture = texture
 _sprite.hframes = columns
 _sprite.vframes = rows
 _sprite.offset = Vector2(0,offset_y)
 var index := int(_anim_time*fps)
 _sprite.frame = frames[mini(index,frames.size()-1) if state in ["dead","attack","mugic","dash"] else index%frames.size()]
 _sprite.flip_h = _dash_visual_left if state == "dash" else _face_left
 _sprite.position.y = -height
 queue_redraw()
