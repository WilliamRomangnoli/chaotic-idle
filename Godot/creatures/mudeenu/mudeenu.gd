extends CombatCreature
const NORMAL = preload("res://creatures/mudeenu/mudeenu_sheet.png")
const OUTLINE = preload("res://creatures/mudeenu/mudeenu_outline.png")
const DASH = preload("res://creatures/mudeenu/mudeenu_dash.png")
const MUGIC = preload("res://creatures/mudeenu/mudeenu_mugic.png")
const DASH_OUTLINE = preload("res://creatures/mudeenu/mudeenu_dash_outline.png")
const MUGIC_OUTLINE = preload("res://creatures/mudeenu/mudeenu_mugic_outline.png")
var strike_ready := true
func _ready() -> void:
 super._ready()
 _update_animation(0.0, false)
var mugic_timer := 0.0
func set_invisible_strike(value: bool) -> void:
 strike_ready = value
func play_mugic() -> void:
 mugic_timer = 0.85
func _update_animation(delta: float, running: bool) -> void:
 mugic_timer = maxf(0.0,mugic_timer-delta)
 _dash_visual_timer = maxf(0.0,_dash_visual_timer-delta)
 var state := "idle"
 var frames: Array = [0,1,2,3,4,5]
 var fps := 5.0
 var texture: Texture2D = OUTLINE if strike_ready else NORMAL
 var columns := 8
 var rows := 5
 var offset_y := -60.0
 if _dead:
  state = "dead"; frames = [32,33,34,35]; fps = 6.0; texture = NORMAL
 elif _dash_visual_timer > 0.0:
  state = "dash"; frames = range(14); fps = 38.9; texture = DASH_OUTLINE if strike_ready else DASH; columns = 14; rows = 1
 elif mugic_timer > 0.0:
  state = "mugic"; frames = range(7); fps = 8.24; texture = MUGIC_OUTLINE if strike_ready else MUGIC; columns = 7; rows = 1; offset_y = -76.0
 elif _punch_timer > 0.0 or _cast_timer > 0.0:
  state = "attack"; frames = range(21,28); fps = 24.0
 elif velocity.length() > 10.0:
  state = "run" if running else "walk"; frames = range(14,21) if running else range(6,14); fps = 12.0 if running else 8.0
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
