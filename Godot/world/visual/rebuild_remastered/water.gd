extends Node2D
const FALL = preload("res://world/visual/rebuild_remastered/cordac_falls_waterfall.png")
const FACE = preload("res://world/visual/rebuild_remastered/cordac_formation.png")
const RIVER = preload("res://world/visual/rebuild_remastered/river.png")
const MIST = preload("res://world/visual/rebuild_remastered/original/agua/neblina.png")
const SHADER = preload("res://world/visual/rebuild_remastered/water.gdshader")
var mist: Array[Sprite2D] = []
var elapsed := 0.0
func art(tex: Texture2D, pos: Vector2, dimensions: Vector2, depth: int, animated: bool = false) -> Sprite2D:
 var s := Sprite2D.new()
 s.texture = tex
 s.centered = false
 s.position = pos
 s.scale = dimensions / tex.get_size()
 s.z_index = depth
 if animated:
  var mat := ShaderMaterial.new()
  mat.shader = SHADER
  s.material = mat
 add_child(s)
 return s
func _ready() -> void:
 art(preload("res://world/visual/rebuild_remastered/north_wall.png"),Vector2.ZERO,Vector2(4096,1280),-9)
 art(preload("res://world/visual/rebuild_remastered/crater_original.png"),Vector2(1648,1110),Vector2(800,690),-8)
 # One continuous waterfall per source, across the wall and crater seam.
 # Keep the original width and endpoint; one UV domain prevents animation seams.
 for x in [2004.87,2091.13]:
  art(FALL,Vector2(x-13.5,316.5),Vector2(27,1373.5),-6,true)
  var cloud := art(MIST,Vector2(x-48,1650),Vector2(96,48),-4)
  cloud.modulate.a = 0.25
  mist.append(cloud)
 # Lab physics barrier; training/PvP use north_geometry.gd.
 var body := StaticBody2D.new()
 var shape := CollisionPolygon2D.new()
 var points := PackedVector2Array([Vector2.ZERO,Vector2(4096,0)])
 var feet = preload("res://world/visual/rebuild_remastered/north_geometry.gd").FEET
 for i in range(128,-1,-1):
  points.append(Vector2(i*32,float(feet[i])))
 shape.polygon = points
 body.add_child(shape)
 add_child(body)
func _process(delta: float) -> void:
 elapsed += delta
 for i in range(mist.size()):
  mist[i].modulate.a = 0.36 + 0.12*sin(elapsed*1.5+float(i)*2.0)
