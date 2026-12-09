extends RefCounted
var source
var SIZE: Vector2
var _tempo := 0.0
var initialized := false
var combat_mode := false
var trees := {}
var fallen := {}
func _init(key: String, combat: bool = false) -> void:
	combat_mode = combat
	match key:
		"mipedim_oasis": source = ExploreMapaMipedim.new()
		"crystal_cave": source = ExploreMapaExportado.new("caverna_de_cristal", "a caverna")
		"lava_pond": source = ExploreMapaExportado.new("lagoa_de_lava", "a lagoa")
		"storm_tunnel": source = ExploreMapaExportado.new("tunel_da_tempestade", "o túnel")
		"fear_valley": source = ExploreMapaValeDoMedo.new()
		"glacial_plains": source = ExploreMapaTiled.new("pdf-p24-c07", "planicies_glaciais", "Planícies Glaciais", "as planícies")
	SIZE = Vector2(source.largura, source.altura)
	if not _free(source.chegada):
		var origin: Vector2 = source.chegada
		for radius in range(4, 257, 4):
			for i in range(32):
				var candidate := origin + Vector2.from_angle(TAU * i / 32.0) * radius
				if _free(candidate):
					source.chegada = candidate
					return
func reset_trees() -> void:
	pass
func make_tileset() -> TileSet:
	return null
func in_abyss(_p: Vector2) -> bool:
	return false
func step(p: Vector2, motion: Vector2) -> Vector2:
	var count := maxi(1, ceili(motion.length() / 2.0))
	var d := motion / count
	for i in range(count):
		if _free(p + Vector2(d.x, 0)):
			p.x += d.x
		if _free(p + Vector2(0, d.y)):
			p.y += d.y
	return p
func _free(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, SIZE).has_point(p) and (combat_mode or source.pode_ficar(p))
func update_chunks(world: Node2D, active: Dictionary, pos: Vector2, _tileset: TileSet) -> void:
	if not initialized:
		initialized = true
		if source.has_method("criar_fundo"):
			var bg: Node2D = source.criar_fundo()
			if bg != null:
				bg.z_index = -20
				world.add_child(bg)
		for d in source.pecas:
			var piece := ExplorePecas.criar(d, source)
			piece.perim = self
			world.add_child(piece)
		for d in source.teto:
			var piece := ExplorePecas.criar(d, source)
			piece.perim = self
			piece.z_index = 10
			world.add_child(piece)
	var center := Vector2i(floori(pos.x / 512.0), floori(pos.y / 512.0))
	var wanted := {}
	for y in range(maxi(0, center.y - 2), mini(source.linhas, center.y + 3)):
		for x in range(maxi(0, center.x - 2), mini(source.colunas, center.x + 3)):
			var k := Vector2i(x,y)
			wanted[k] = true
			if active.has(k):
				continue
			var nodes: Array = []
			var ground: Node2D = source.criar_chao(x,y)
			ground.z_index = -10
			world.add_child(ground)
			nodes.append(ground)
			for o in source.objetos(x,y):
				if o.textura == null:
					continue
				var sprite := Sprite2D.new()
				var art: Rect2 = o.arte()
				var anchor: Vector2 = o.pes
				sprite.texture = o.textura
				sprite.region_enabled = true
				sprite.region_rect = o.fonte
				if not o.fonte.has_area():
					sprite.region_rect = Rect2(Vector2.ZERO, o.textura.get_size())
				var root := Node2D.new()
				root.position = anchor
				sprite.position = art.get_center() - anchor
				sprite.scale = art.size / sprite.region_rect.size
				sprite.flip_h = o.virado
				root.add_child(sprite)
				world.add_child(root)
				nodes.append(root)
			active[k] = nodes
	for k in active.keys():
		if not wanted.has(k):
			for node in active[k]:
				node.queue_free()
			active.erase(k)

func cover(_card: int, _a: Vector2, _b: Vector2) -> bool:
	return false
func tick_trees(_delta: float, _players: Array) -> void:
	pass
func prop_radius(_entry: Array) -> float:
	return 0.0
func impact_tree(_id: int, _direction: Vector2) -> void:
	pass
