extends CombatCreature
const MUDEENU_FX = preload("res://creatures/mudeenu/mudeenu_vfx.gd")
var mudeenu_frames: Dictionary = {}
var mudeenu_fx: Node2D
var strike_ready := true
var locomotion_phase := 0.0
var locomotion_axis := "horizontal"
var was_moving := false
func set_invisible_strike(value: bool) -> void:
 strike_ready = value
func play_hurt_visual(age: float) -> void:
 if not _dead:
  _show_mudeenu("hurt", int(age * 24.0), _face_left)
var mugic_timer := 0.0
var passive_timer := 0.0
func _ready() -> void:
 super._ready()
 for key in ["idle","walk","walk_up","walk_down","run","dash","punch","hurt","dead","passive","mugic"]:
  var textures: Array[Texture2D] = []
  for i in range(36 if key == "mugic" else (16 if key in ["walk","run"] else 8)):
   textures.append(load("res://creatures/mudeenu/animation_v2/%s/%02d.png" % [key,i]) as Texture2D)
  mudeenu_frames[key] = textures
  var outlines: Array[Texture2D] = []
  for i in range(textures.size()):
   outlines.append(load("res://creatures/mudeenu/animation_v2/%s_outline/%02d.png" % [key,i]) as Texture2D)
  mudeenu_frames[key + "_outline"] = outlines
 mudeenu_fx = MUDEENU_FX.new()
 add_child(mudeenu_fx)
 _show_mudeenu("idle",0,false)
func play_mugic() -> void:
 mugic_timer = 3.0
 _state = "mugic"
 _anim_time = 0.0
func play_passive() -> void:
 passive_timer = 0.8
 _state = "passive"
 _anim_time = 0.0
func _show_mudeenu(key: String, index: int, left: bool) -> void:
 var textures: Array = mudeenu_frames[key + "_outline" if strike_ready and key != "dead" else key]
 _sprite.frame = 0
 _sprite.hframes = 1
 _sprite.vframes = 1
 _sprite.texture = textures[clampi(index,0,textures.size()-1)]
 _sprite.scale = Vector2.ONE * SPRITE_SCALE
 _sprite.offset = Vector2(0,-54)
 _sprite.flip_h = false if key in ["walk_up","walk_down"] else not left
 _sprite.position.y = -height
func _update_animation(delta: float, running: bool) -> void:
 mugic_timer = maxf(0.0,mugic_timer-delta)
 passive_timer = maxf(0.0,passive_timer-delta)
 _dash_visual_timer = maxf(0.0,_dash_visual_timer-delta)
 var state := "idle"
 if _dead:
  state = "dead"
 elif mugic_timer > 0.0:
  state = "mugic"
 elif _dash_visual_timer > 0.0:
  state = "dash"
 elif passive_timer > 0.0:
  state = "passive"
 elif _punch_timer > 0.0 or _cast_timer > 0.0:
  state = "punch"
 elif _invuln > 0.30:
  state = "hurt"
 elif velocity.length() > 10.0:
  var ax := absf(velocity.x)
  var ay := absf(velocity.y)
  if ax > ay * 1.15:
   locomotion_axis = "horizontal"
  elif ay > ax * 1.15:
   locomotion_axis = "vertical"
  state = "walk_up" if velocity.y < 0.0 else "walk_down"
  if locomotion_axis == "horizontal":
   state = "run" if running or velocity.length() > walk_speed + 20.0 else "walk"
 if state != _state:
  _state = state
  _anim_time = 0.0
 _anim_time += delta
 var fps := float({"idle":8,"walk":16,"walk_up":14 if running else 10,"walk_down":14 if running else 10,"run":16,"dash":22,"punch":26,"hurt":18,"dead":10,"passive":10,"mugic":12}[state])
 var index := int(_anim_time*fps)
 var moving := state in ["walk","walk_up","walk_down","run"]
 if moving:
  var count: int = mudeenu_frames[state].size()
  if not was_moving:
   locomotion_phase = 0.0
  locomotion_phase = fposmod(locomotion_phase + delta * fps / float(count), 1.0)
  index = mini(int(locomotion_phase * count), count - 1)
 elif state == "idle":
  index %= 8
 was_moving = moving
 if state == "dash":
  index = int((1.0-_dash_visual_timer/DASH_VISUAL_TIME)*8.0)
 _show_mudeenu(state,index,false if state in ["walk_up","walk_down"] else (_dash_visual_left if state == "dash" else _face_left))
 if is_instance_valid(mudeenu_fx):
  mudeenu_fx.call("update_effects",delta,state,velocity)
 queue_redraw()
