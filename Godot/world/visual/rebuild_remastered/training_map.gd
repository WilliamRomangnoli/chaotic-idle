extends RefCounted
const NORTH = preload("res://world/visual/rebuild_remastered/north_geometry.gd")
const SIZE := Vector2(4096,4096)
const CHUNK := 512
const GROUND = preload("res://world/visual/rebuild_remastered/ground.gd")
const WATER = preload("res://world/visual/rebuild_remastered/water.gd")
const ATLAS = preload("res://world/visual/rebuild_remastered/original/cordac_props.webp")
const CLIFF = preload("res://world/visual/rebuild_remastered/original/paredoes/parede-reta.png")
static var buckets: Dictionary = build_buckets()
static var textures: Dictionary = {}
static func build_buckets() -> Dictionary:
 var result := {}
 var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/visual/rebuild_remastered/props.json"))
 for entry in rows:
  var key := Vector2i(floori(float(entry[0])/CHUNK),floori(float(entry[1])/CHUNK))
  if not result.has(key): result[key] = []
  result[key].append(entry)
 return result
static func allowed(p: Vector2) -> bool:
 if not Rect2(Vector2(6,6),SIZE-Vector2(12,12)).has_point(p): return false
 if NORTH.north_blocked(p): return false
 var d := p-Vector2(2048,1455)
 var a := atan2(d.y/334.8,d.x/388.8)
 var rough := 13*sin(5*a+0.3)+12*sin(9*a+1.4)+6*sin(19*a-0.8)
 if Vector2(d.x/(409.8+rough/2),d.y/(355.8+0.425*rough)).length_squared() < 1.0: return false
 var k := Vector2i(floori(p.x/CHUNK),floori(p.y/CHUNK))
 for y in range(k.y-1,k.y+2):
  for x in range(k.x-1,k.x+2):
   for e in buckets.get(Vector2i(x,y),[]):
    if e[4] and p.distance_squared_to(Vector2(float(e[0]),float(e[1]))) < pow(maxf(5.0,float(e[2])*0.09)+6.0,2): return false
 return true
static func step(pos: Vector2, motion: Vector2) -> Vector2:
 var count := maxi(1,ceili(motion.length()/4.0))
 var d := motion/float(count)
 for i in range(count):
  if allowed(pos+d): pos += d
  else:
   if allowed(pos+Vector2(d.x,0)): pos.x += d.x
   if allowed(pos+Vector2(0,d.y)): pos.y += d.y
 return pos
static func make_tileset() -> TileSet:
 return TileSet.new()
static func update_chunks(parent: Node2D, active: Dictionary, focus: Vector2, _tiles: TileSet) -> void:
 var root_key := Vector2i(-99,-99)
 if not active.has(root_key):
  var world := Node2D.new()
  world.y_sort_enabled = true
  world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
  parent.add_child(world)
  active[root_key] = [world]
  world.add_child(GROUND.new())
  world.add_child(WATER.new())
  var ambient := CanvasModulate.new()
  ambient.color = Color(0.98,1.0,0.96)
  world.add_child(ambient)
 var world: Node2D = active[root_key][0]
 var center := Vector2i(floori(focus.x/CHUNK),floori(focus.y/CHUNK))
 for key in active.keys():
  if key == root_key: continue
  if absi(key.x-center.x)>2 or absi(key.y-center.y)>2:
   for node in active[key]:
    node.hide()
    node.queue_free()
   active.erase(key)
 for y in range(maxi(0,center.y-2),mini(8,center.y+3)):
  for x in range(maxi(0,center.x-2),mini(8,center.x+3)):
   var key := Vector2i(x,y)
   if active.has(key): continue
   var nodes: Array = []
   for e in buckets.get(key,[]):
    var idx := int(e[3])
    var cell := float(ATLAS.get_width())/4.0
    if not textures.has(idx):
     var tex := AtlasTexture.new()
     tex.atlas = ATLAS
     tex.region = Rect2(float(idx%4)*cell+2,floorf(float(idx)/4.0)*cell+2,cell-4,cell-4)
     tex.filter_clip = true
     textures[idx] = tex
    var prop := Node2D.new()
    prop.position = Vector2(float(e[0]),float(e[1]))
    world.add_child(prop)
    var art := Sprite2D.new()
    art.texture = textures[idx]
    art.scale = Vector2.ONE*float(e[2])/(cell-4)
    art.position.y = -float(e[2])*0.42
    prop.add_child(art)
    nodes.append(prop)
   active[key] = nodes
