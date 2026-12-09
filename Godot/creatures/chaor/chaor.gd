extends CombatCreature
const CHAOR_FX = preload("res://creatures/chaor/chaor_vfx.gd")
var chaor_frames: Dictionary = {}
var chaor_fx: Node2D
var mugic_timer := 0.0
var passive_timer := 0.0
func _ready() -> void:
 super._ready()
 for key in ["idle","walk","walk_up","walk_down","run","dash","punch","hurt","dead","passive","mugic"]:
  var textures: Array[Texture2D] = []
  for i in range(36 if key == "mugic" else 8):
   textures.append(load("res://creatures/chaor/animation_v2/%s/%02d.png" % [key,i]) as Texture2D)
  chaor_frames[key] = textures
 chaor_fx = CHAOR_FX.new()
 add_child(chaor_fx)
 _show_chaor("idle",0,false)
func play_hurt_visual(age: float) -> void:
 _show_chaor("hurt", mini(int(age * 18.0), 7), _face_left)
func play_mugic() -> void:
 mugic_timer = 3.0
 _state = "mugic"
 _anim_time = 0.0
func play_passive() -> void:
 passive_timer = 0.8
 _state = "passive"
 _anim_time = 0.0
func _show_chaor(key: String, index: int, left: bool) -> void:
 var textures: Array = chaor_frames[key]
 _sprite.frame = 0
 _sprite.hframes = 1
 _sprite.vframes = 1
 _sprite.texture = textures[clampi(index,0,textures.size()-1)]
 _sprite.scale = Vector2.ONE * SPRITE_SCALE
 _sprite.offset = Vector2(0,-54)
 # V2 lateral artwork faces left; vertical/front poses retain their original orientation.
 _sprite.flip_h = not left if key in ["idle","walk","run","dash","punch","hurt","dead"] else (false if key in ["walk_up","walk_down"] else left)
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
  state = "walk_up" if velocity.y < 0.0 else "walk_down"
  if absf(velocity.x) >= absf(velocity.y):
   state = "run" if running else "walk"
 if state != _state:
  _state = state
  _anim_time = 0.0
 _anim_time += delta
 var fps := float({"idle":8,"walk":10,"walk_up":14 if running else 10,"walk_down":14 if running else 10,"run":14,"dash":22,"punch":26,"hurt":18,"dead":10,"passive":10,"mugic":12}[state])
 var index := int(_anim_time*fps)
 if state in ["idle","walk","walk_up","walk_down","run"]:
  index %= 8
 if state == "dash":
  index = int((1.0-_dash_visual_timer/DASH_VISUAL_TIME)*8.0)
 _show_chaor(state,index,false if state in ["walk_up","walk_down"] else (_dash_visual_left if state == "dash" else _face_left))
 if is_instance_valid(chaor_fx):
  chaor_fx.call("update_effects",delta,state,velocity)
 queue_redraw()
