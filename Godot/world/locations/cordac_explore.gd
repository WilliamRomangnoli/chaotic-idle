extends RefCounted
const SIZE := Vector2(8192, 8192)
const CHUNK := 1024
const TILE := 128
const TREES = [preload("res://world/locations/tree.png"), preload("res://world/locations/tree_1.png"), preload("res://world/locations/tree_2.png"), preload("res://world/locations/tree_3.png")]
const ROCKS = [preload("res://world/locations/rock.png"), preload("res://world/locations/rock_1.png"), preload("res://world/locations/rock_2.png")]
const ATLAS = preload("res://world/locations/modular/terrain.png")
static var abyss := PackedVector2Array([Vector2(3200, 0), Vector2(2942, 0), Vector2(2913, 144), Vector2(2835, 213), Vector2(2680, 281), Vector2(2563, 326), Vector2(2408, 339), Vector2(2311, 398), Vector2(2214, 504), Vector2(2097, 586), Vector2(1971, 669), Vector2(1845, 712), Vector2(1757, 786), Vector2(1680, 820), Vector2(1573, 850), Vector2(1464, 925), Vector2(1476, 997), Vector2(1584, 1038), Vector2(1670, 1096), Vector2(1767, 1127), Vector2(1870, 1183), Vector2(1990, 1230), Vector2(2097, 1245), Vector2(2194, 1300), Vector2(2301, 1377), Vector2(2388, 1457), Vector2(2485, 1503), Vector2(2602, 1552), Vector2(2738, 1600), Vector2(2893, 1649), Vector2(3029, 1707), Vector2(3200, 1746)])
static var objects: Array = _load_objects()
static var index: Dictionary = _index_objects()
static func _load_objects() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://world/locations/explore_objects.json"))
	return data if data is Array else []
static func cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))
static func _index_objects() -> Dictionary:
	var result := {}
	for item in objects:
		var key := cell(Vector2(float(item.x), float(item.y)))
		if not result.has(key): result[key] = []
		result[key].append(item)
	return result
static func allowed(p: Vector2) -> bool:
	if not Rect2(Vector2(30,30), SIZE - Vector2(60,60)).has_point(p): return false
	if p.x < 3230 and p.y < 1830:
		if Geometry2D.is_point_in_polygon(p, abyss): return false
		for i in range(abyss.size()):
			var edge := Geometry2D.get_closest_point_to_segment(p, abyss[i], abyss[(i+1)%abyss.size()])
			if p.distance_squared_to(edge) < 576.0: return false
	var key := cell(p)
	for y in range(-1,2):
		for x in range(-1,2):
			for item in index.get(key + Vector2i(x,y), []):
				var center := Vector2(float(item.x), float(item.y))
				var radius := float(item.r)
				if p.distance_squared_to(center) < radius * radius: return false
	return true
static func step(pos: Vector2, motion: Vector2) -> Vector2:
	if allowed(pos + motion): return pos + motion
	var horizontal := pos + Vector2(motion.x,0)
	if allowed(horizontal): pos = horizontal
	var vertical := pos + Vector2(0,motion.y)
	if allowed(vertical): pos = vertical
	return pos
static func make_tileset() -> TileSet:
	var source := TileSetAtlasSource.new()
	source.texture = ATLAS
	source.texture_region_size = Vector2i(TILE,TILE)
	for i in range(8): source.create_tile(Vector2i(i,0))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE,TILE)
	ts.add_source(source,0)
	return ts
static func update_chunks(parent: Node2D, active: Dictionary, focus: Vector2, tileset: TileSet) -> void:
	var center := cell(focus)
	var wanted := {}
	for y in range(maxi(0,center.y-1),mini(8,center.y+2)):
		for x in range(maxi(0,center.x-1),mini(8,center.x+2)):
			var key := Vector2i(x,y)
			wanted[key] = true
			if not active.has(key): active[key] = _spawn(parent,key,tileset)
	for key in active.keys():
		if not wanted.has(key):
			for node in active[key]:
				parent.remove_child(node)
				node.queue_free()
			active.erase(key)
static func _spawn(parent: Node2D, key: Vector2i, tileset: TileSet) -> Array:
	var nodes: Array = []
	var ground := TileMapLayer.new()
	ground.tile_set = tileset
	ground.position = Vector2(key * CHUNK)
	ground.z_index = -20
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for y in range(8):
		for x in range(8):
			var gx := key.x*8+x
			var gy := key.y*8+y
			var green := sin(gx*0.31)+cos(gy*0.37)+sin((gx+gy)*0.65)>0.65
			var variant := absi(gx*31+gy*17+gx*gy*3)%4
			ground.set_cell(Vector2i(x,y),0,Vector2i(variant+4 if green else variant,0))
	parent.add_child(ground)
	nodes.append(ground)
	if key.x < 4 and key.y < 2:
		var landmark := Sprite2D.new()
		landmark.texture = load("res://world/locations/modular/landmark_%d_%d.png" % [key.x,key.y]) as Texture2D
		landmark.centered = false
		landmark.position = ground.position
		landmark.z_index = -19
		landmark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		parent.add_child(landmark)
		nodes.append(landmark)
	for item in index.get(key,[]):
		if not item.has("texture") and not item.has("kind"): continue
		var sprite := Sprite2D.new()
		sprite.position = Vector2(float(item.x),float(item.y))
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if item.has("texture"):
			sprite.texture = load("res://world/locations/"+str(item.texture)) as Texture2D
			sprite.centered = false
			sprite.offset = Vector2(float(item.offset[0]),float(item.offset[1]))
		else:
			var variant := absi(int(item.x)*31+int(item.y)*17)
			sprite.texture = TREES[variant%TREES.size()] if item.kind == "tree" else ROCKS[variant%ROCKS.size()]
			sprite.scale = Vector2(2,2)
			sprite.offset = Vector2(0,-48) if item.kind == "tree" else Vector2(0,-40)
		parent.add_child(sprite)
		nodes.append(sprite)
	return nodes
