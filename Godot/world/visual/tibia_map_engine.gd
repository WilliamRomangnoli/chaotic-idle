extends Node2D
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
const TILE := 32
const SIDE := 30
func terrain(x: int, y: int) -> int:
	var p := Vector2(x-14.5,y-7.0)
	if y < 3: return 3
	if p.length() < 4.0 or (absf(p.x) < 1.6 and y < 7): return 4
	var q := Vector2((x-14.5)/10.0,(y-16.0)/9.0)
	if absf(q.length()-1.0) < 0.17 or (absf(p.x)<1.7 and y>23): return 1
	if p.length()<5.0: return 3
	return 2 if (x*17+y*31)%7 < 2 else 0
func _ready() -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ground := TileMapLayer.new()
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(TILE,TILE)
	var source := TileSetAtlasSource.new()
	source.texture = ATLAS
	source.texture_region_size = Vector2i(TILE,TILE)
	for y in range(5):
		for x in range(8): source.create_tile(Vector2i(x,y))
	tiles.add_source(source,0)
	ground.tile_set = tiles
	ground.z_index = -20
	add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 181
	for y in range(SIDE):
		for x in range(SIDE):
			var kind := terrain(x,y)
			ground.set_cell(Vector2i(x,y),0,Vector2i(rng.randi_range(0,7),kind))
			var pos := Vector2(x*TILE+16,y*TILE+16)
			if kind == 4 or y < 3:
				block_tile(pos)
			elif kind != 1 and rng.randf() < 0.13:
				decoration(pos)
	for y in range(4,29,2):
		for x in range(1,29,2):
			if terrain(x,y) not in [0,2] or Vector2(x-15,y-15).length()<2.5: continue
			if rng.randf() > 0.55: continue
			var pos := Vector2(x*TILE+16,y*TILE+16)
			var kind := rng.randi_range(0,5)
			if kind == 0: object_at(pos,ROCK,48.0,15.0)
			elif kind == 1: object_at(pos,PINK,108.0,12.0)
			elif kind == 2: object_at(pos,BUSH,36.0,9.0)
			else: object_at(pos,TREE_A if kind%2 == 0 else TREE_B,rng.randf_range(88,120),12.0)
	for x in range(1,30,2):
		if x not in [13,15,17]: object_at(Vector2(x*32,88),CLIFF,68.0,14.0)
	var waterfall := Sprite2D.new()
	waterfall.texture = FALLS
	waterfall.position = Vector2(480,120)
	waterfall.scale = Vector2.ONE * (150.0 / FALLS.get_height())
	waterfall.z_index = -5
	add_child(waterfall)
func block_tile(p: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = p
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32,32)
	shape.shape = rect
	body.add_child(shape)
	add_child(body)
func decoration(p: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = FLOWERS if int(p.x+p.y)%3 == 0 else FERN
	s.position = p
	s.scale = Vector2.ONE * (24.0 / s.texture.get_height())
	s.z_index = -10
	add_child(s)
func object_at(p: Vector2, tex: Texture2D, height: float, radius: float) -> void:
	var body := StaticBody2D.new()
	body.position = p
	add_child(body)
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	collision.shape = circle
	body.add_child(collision)
	var shadow := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(24):
		var a := TAU * i / 24.0
		points.append(Vector2(cos(a)*radius*1.8,sin(a)*radius*0.55))
	shadow.polygon = points
	shadow.color = Color(0.08,0.12,0.05,0.32)
	shadow.z_index = -1
	body.add_child(shadow)
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2.ONE * (height / tex.get_height())
	s.offset = Vector2(0,-tex.get_height()*0.5+3)
	body.add_child(s)
