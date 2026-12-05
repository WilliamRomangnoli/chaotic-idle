extends RefCounted
const ATLAS = preload("res://world/visual/world_atlas_181.png")
const TREE_A = preload("res://world/visual/map_assets/arvore-a.png")
const TREE_B = preload("res://world/visual/map_assets/arvore-b.png")
const ROCK = preload("res://world/visual/map_assets/rocha-angular.png")
const FERN = preload("res://world/visual/map_assets/samambaias.png")
const PINK = preload("res://world/visual/map_assets/pink.png")
const BUSH = preload("res://world/visual/map_assets/bush.png")
const FLOWERS = preload("res://world/visual/map_assets/flowers.png")
const FALLS = preload("res://world/visual/map_assets/falls.png")
const CLIFF = preload("res://world/visual/map_assets/cliff.png")
const WATER_FX = preload("res://world/visual/cordac_water_fx.gd")
const FALL_SHADER = preload("res://world/visual/cordac_falls.gdshader")
const EDGE_ATLAS = preload("res://world/visual/cordac_edges_184.png")
const TILE := 32
const SIDE := 40
static func terrain(x: int, y: int) -> int:
	var p := Vector2(x-14.5,y-7.0)
	if y < 3: return 3
	if x >= 30 or y >= 30:
		if (absf(float(x)-14.5)<1.7 and y>=30) or (absf(float(y)-25.0)<1.5 and x>=25) or (absf(float(x)-34.0)<1.5 and y>=25) or (absf(float(y)-35.0)<1.5 and x>=14): return 1
		return 2 if (x*17+y*31)%7 < 2 else 0
	if p.length() < 4.0 or (absf(p.x) < 1.6 and y < 7): return 4
	if x >= 20 and absf(float(y)-25.0)<1.5: return 1
	var q := Vector2((x-14.5)/10.0,(y-16.0)/9.0)
	if absf(q.length()-1.0) < 0.17 or (absf(p.x)<1.7 and y>23): return 1
	if p.length()<5.0: return 3
	return 2 if (x*17+y*31)%7 < 2 else 0
const SIZE := Vector2(1280,1280)
static var layout: Dictionary = build_layout()
static func build_layout() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 181
	var cells: Array = []
	var objects: Array = []
	var decorations: Array = []
	for y in range(SIDE):
		for x in range(SIDE):
			var kind := terrain(x,y)
			cells.append(Vector2i(rng.randi_range(0,7),kind))
			var pos := Vector2(x*TILE+16,y*TILE+16)
			if kind != 4 and y >= 3 and kind != 1 and rng.randf() < 0.13:
				decorations.append(pos)
	for y in range(4,SIDE-1,2):
		for x in range(1,SIDE-1,2):
			if terrain(x,y) not in [0,2] or Vector2(x-15,y-15).length()<2.5: continue
			if rng.randf() > 0.55: continue
			if Vector2(x*32+16,y*32+16).distance_to(Vector2(480,912)) < 40.0: continue
			if Vector2(x*32+16,y*32+16).distance_to(Vector2(480,784)) < 40.0: continue
			var pos := Vector2(x*TILE+16,y*TILE+16) + Vector2(rng.randi_range(-7,7),rng.randi_range(-7,7))
			var kind := rng.randi_range(0,5)
			if kind == 0: objects.append([pos,ROCK,48.0,15.0])
			elif kind == 1: objects.append([pos,PINK,108.0,12.0])
			elif kind == 2: objects.append([pos,BUSH,36.0,9.0])
			else: objects.append([pos,TREE_A if kind%2 == 0 else TREE_B,rng.randf_range(88,120),12.0])
	for x in range(1,SIDE,2):
		if x not in [13,15,17]: objects.append([Vector2(x*32,88),CLIFF,68.0,14.0])
	return {"cells":cells,"objects":objects,"decorations":decorations}
static func allowed(p: Vector2) -> bool:
	if not Rect2(Vector2(6,6),SIZE-Vector2(12,12)).has_point(p): return false
	for offset in [Vector2.ZERO,Vector2(6,0),Vector2(-6,0),Vector2(0,6),Vector2(0,-6)]:
		var q: Vector2 = p + offset
		var x := floori(q.x/TILE)
		var y := floori(q.y/TILE)
		if y < 3 or terrain(x,y) == 4: return false
	for item in layout.objects:
		if p.distance_squared_to(item[0]) < pow(float(item[3])+6.0,2): return false
	return true
static func step(pos: Vector2, motion: Vector2) -> Vector2:
	var count := maxi(1,ceili(motion.length()/4.0))
	var delta := motion/float(count)
	for i in range(count):
		if allowed(pos+delta): pos += delta
		else:
			if allowed(pos+Vector2(delta.x,0)): pos.x += delta.x
			if allowed(pos+Vector2(0,delta.y)): pos.y += delta.y
	return pos
static func make_tileset() -> TileSet:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(TILE,TILE)
	var source := TileSetAtlasSource.new()
	source.texture = ATLAS
	source.texture_region_size = Vector2i(TILE,TILE)
	for y in range(5):
		for x in range(8): source.create_tile(Vector2i(x,y))
	tiles.add_source(source,0)
	var edges := TileSetAtlasSource.new()
	edges.texture = EDGE_ATLAS
	edges.texture_region_size = Vector2i(TILE,TILE)
	for y in range(5):
		for x in range(1,16): edges.create_tile(Vector2i(x,y))
	tiles.add_source(edges,1)
	return tiles
static func update_chunks(parent: Node2D, active: Dictionary, _focus: Vector2, tiles: TileSet) -> void:
	if active.has(Vector2i.ZERO): return
	var world := Node2D.new()
	world.y_sort_enabled = true
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(world)
	active[Vector2i.ZERO] = [world]
	var ground := TileMapLayer.new()
	ground.tile_set = tiles
	ground.z_index = -20
	world.add_child(ground)
	for y in range(SIDE):
		for x in range(SIDE): ground.set_cell(Vector2i(x,y),0,layout.cells[y*SIDE+x])
	var borders := TileMapLayer.new()
	borders.tile_set = tiles
	borders.z_index = -19
	world.add_child(borders)
	for y in range(SIDE):
		for x in range(SIDE):
			var kind := terrain(x,y)
			var target := -1
			var mask := 0
			var dirs := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
			for i in range(4):
				var q: Vector2i = Vector2i(x,y)+dirs[i]
				if q.x < 0 or q.y < 0 or q.x >= SIDE or q.y >= SIDE: continue
				var neighbor := terrain(q.x,q.y)
				if neighbor == kind or neighbor == 4: continue
				if target == -1: target = neighbor
				if neighbor == target: mask |= 1 << i
			if mask > 0: borders.set_cell(Vector2i(x,y),1,Vector2i(mask,target))
	for p in layout.decorations: decoration(world,p)
	for item in layout.objects: object_at(world,item[0],item[1],item[2],item[3])
	var waterfall := Sprite2D.new()
	waterfall.texture = FALLS
	waterfall.position = Vector2(480,120)
	waterfall.scale = Vector2.ONE * (150.0 / FALLS.get_height())
	waterfall.z_index = -5
	world.add_child(waterfall)
	var material := ShaderMaterial.new()
	material.shader = FALL_SHADER
	waterfall.material = material
	var fx := WATER_FX.new()
	fx.z_index = -4
	for y in range(SIDE):
		for x in range(SIDE):
			if terrain(x,y) == 4: fx.water_cells.append(Vector2(x*TILE,y*TILE))
	world.add_child(fx)
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.98, 1.0, 0.96)
	world.add_child(ambient)
static func decoration(parent: Node2D, p: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = FLOWERS if int(p.x+p.y)%3 == 0 else FERN
	s.position = p
	s.scale = Vector2.ONE * (24.0 / s.texture.get_height())
	s.z_index = -10
	parent.add_child(s)
static func object_at(parent: Node2D, p: Vector2, tex: Texture2D, height: float, radius: float) -> void:
	var body := Node2D.new()
	body.position = p
	parent.add_child(body)
	var shadow := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(24):
		var a := TAU * i / 24.0
		points.append(Vector2(cos(a)*radius*1.8,sin(a)*radius*0.55))
	shadow.polygon = points
	shadow.color = Color(0.08,0.12,0.05,0.38)
	shadow.z_index = -1
	body.add_child(shadow)
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2.ONE * (height / tex.get_height())
	s.offset = Vector2(0,-tex.get_height()*0.5+3)
	body.add_child(s)
