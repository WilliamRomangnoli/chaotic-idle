extends CombatCreature
const CHAOR_DASH_SHEET := preload("res://creatures/chaor/chaor_dash_sheet.png")
var mugic_timer := 0.0
func _ready() -> void:
 super._ready()
 _sprite.texture = preload("res://creatures/chaor/chaor_sheet.png")
 _sprite.hframes = 6
 _sprite.vframes = 4
 _sprite.frame = 0
func play_mugic() -> void:
 mugic_timer = 0.85
func _update_animation(delta: float, running: bool) -> void:
 mugic_timer = maxf(0.0, mugic_timer-delta)
 _dash_visual_timer = maxf(0.0, _dash_visual_timer-delta)
 if not _dead and _dash_visual_timer > 0.0:
  _show_dash(CHAOR_DASH_SHEET)
  return
 var state := "idle"
 var frames: Array = [0,1]
 var fps := 2.0
 if _dead:
  state = "dead"; frames = [20,21,22,23]; fps = 6.0
 elif mugic_timer > 0.0:
  state = "mugic"; frames = [0,1,2,3,4]; fps = 6.0
 elif _punch_timer > 0.0 or _cast_timer > 0.0:
  state = "attack"; frames = [12,13,14]; fps = 12.0
 elif velocity.length() > 10.0:
  state = "run" if running else "walk"
  frames = [9,10,11] if running else [5,6,7,8]; fps = 12.0 if running else 8.0
 else:
  if facing.y < -0.5: frames = [3]
  elif absf(facing.x) > 0.5: frames = [2]
 if state != _state:
  _state = state; _anim_time = 0.0
 _anim_time += delta
 var index := int(_anim_time*fps)
 _sprite.frame = 0
 if state == "mugic":
  _sprite.texture = preload("res://creatures/chaor/chaor_mugic_sheet.png")
  _sprite.hframes = 5
  _sprite.vframes = 1
  _sprite.offset.y = -76.0
 else:
  _sprite.texture = preload("res://creatures/chaor/chaor_sheet.png")
  _sprite.hframes = 6
  _sprite.vframes = 4
  _sprite.offset.y = -60.0
 _sprite.frame = frames[mini(index,frames.size()-1) if state in ["dead","attack","mugic"] else index%frames.size()]
 _sprite.flip_h = _face_left
 _sprite.position.y = -height
 queue_redraw()
