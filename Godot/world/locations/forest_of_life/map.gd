extends RefCounted
const SIZE := Vector2(6016, 3328)
const CHUNK := 512
const ROCK_IDS = [4]
const ROOT := "res://world/locations/forest_of_life/"
const MASK = preload("res://world/locations/forest_of_life/walkable.png")
static var walkable: Image = MASK.get_image()
static var objects: Dictionary = {}
static var fallen: Dictionary = {}
static var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "environment.json"))
static var trees: Dictionary = {}
static var positions: Dictionary = {}
static var initialized := false
static var revision := 0
static func init_environment() -> void:
	if initialized: return
	initialized = true
	for i in env.rows.size():
		var e: Array = env.rows[i]
		trees[i] = e
		positions[Vector2(float(e[0]),float(e[1]))] = i
static func reset_trees() -> void:
	init_environment()
	fallen.clear()
	revision += 1
static func sync_trees(rows: Array) -> void:
	init_environment()
	var previous := fallen.duplicate(true)
	fallen.clear()
	for row in rows: fallen[int(row[0])] = [row[1],row[2],row[3]]
	if previous != fallen: revision += 1
static func prop_radius(e: Array) -> float:
	return float(e[5])
static func impact_tree(ident: int, direction: Vector2) -> void:
	if fallen.has(ident) or not trees.has(ident) or int(trees[ident][3]) != 0: return
	var d := direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	fallen[ident] = [d.x,d.y,0.8]
	revision += 1

static func allowed(p: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, SIZE).has_point(p): return false
	var cell := Vector2i(p / 4.0)
	if walkable.get_pixelv(cell).r > 0.5: return true
	var ids: Array = env.cells.get(str(cell.y * 1504 + cell.x), [])
	if ids.is_empty(): return false
	for ident in ids:
		if not fallen.has(int(ident)) or float(fallen[int(ident)][2]) > 0.0: return false
	return true
static func movement_allowed(p: Vector2) -> bool:
	for offset in [Vector2(0, -6), Vector2(-4, -4), Vector2(-2, -4), Vector2(0, -4), Vector2(2, -4), Vector2(4, -4), Vector2(-4, -2), Vector2(-2, -2), Vector2(0, -2), Vector2(2, -2), Vector2(4, -2), Vector2(-6, 0), Vector2(-4, 0), Vector2(-2, 0), Vector2(0, 0), Vector2(2, 0), Vector2(4, 0), Vector2(6, 0), Vector2(-4, 2), Vector2(-2, 2), Vector2(0, 2), Vector2(2, 2), Vector2(4, 2), Vector2(-4, 4), Vector2(-2, 4), Vector2(0, 4), Vector2(2, 4), Vector2(4, 4), Vector2(0, 6)]:
		if not allowed(p + offset): return false
	return true
static func step(pos: Vector2, motion: Vector2) -> Vector2:
	var count := maxi(1, ceili(motion.length() / 4.0))
	var delta := motion / float(count)
	for i in range(count):
		if movement_allowed(pos + delta):
			pos += delta
		else:
			if movement_allowed(pos + Vector2(delta.x, 0)): pos.x += delta.x
			if movement_allowed(pos + Vector2(0, delta.y)): pos.y += delta.y
	return pos
static func make_tileset() -> TileSet:
	return TileSet.new()
static func update_chunks(parent: Node2D, active: Dictionary, focus: Vector2, _tileset: TileSet) -> void:
	init_environment()
	if objects.is_empty():
		objects = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "objects_by_chunk.json"))
	var center := Vector2i(floori(focus.x / CHUNK), floori(focus.y / CHUNK))
	var wanted := {}
	for y in range(maxi(0, center.y - 2), mini(7, center.y + 3)):
		for x in range(maxi(0, center.x - 2), mini(12, center.x + 3)):
			var key := Vector2i(x, y)
			wanted[key] = true
			if active.has(key): continue
			var tag := "%d_%d" % [x, y]
			var ground := Sprite2D.new()
			ground.texture = load(ROOT + "chunks/" + tag + ".webp") as Texture2D
			ground.centered = false
			ground.position = Vector2(key * CHUNK)
			ground.z_index = -20
			parent.add_child(ground)
			active[key] = [ground]
			var cloud := ColorRect.new()
			cloud.position = ground.position
			cloud.size = Vector2(CHUNK, CHUNK)
			cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cloud.z_index = 8
			cloud.material = preload("res://world/locations/forest_of_life/cloud_material.tres")
			parent.add_child(cloud)
			active[key].append(cloud)
			var air := Node2D.new()
			air.set_script(preload("res://world/locations/forest_of_life/polish_fx.gd"))
			air.position = ground.position
			air.z_index = 3
			air.set("props", objects.get(tag, []))
			parent.add_child(air)
			active[key].append(air)
			var flowers: Array = []
			for candidate in objects.get(tag, []):
				if str(candidate.name).begins_with("flor_") or str(candidate.name).begins_with("moita_"):
					flowers.append(candidate)
			if not flowers.is_empty() and posmod(x * 7 + y * 3, 3) == 0:
				var flower: Dictionary = flowers[posmod(x + y, flowers.size())]
				var visitor := Node2D.new()
				visitor.set_script(preload("res://world/locations/forest_of_life/butterfly.gd"))
				visitor.position = Vector2(float(flower.x), float(flower.y))
				parent.add_child(visitor)
				active[key].append(visitor)
			for obj in objects.get(tag, []):
				var sprite := Sprite2D.new()
				sprite.texture = load(ROOT + "pecas/" + str(obj.name) + ".webp") as Texture2D
				if sprite.texture == null:
					sprite.free()
					continue
				sprite.position = Vector2(float(obj.x), float(obj.y))
				sprite.scale = Vector2.ONE * float(obj.scale)
				sprite.flip_h = bool(obj.flip)
				sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)
				active[key].append(sprite)
				if positions.has(sprite.position):
					sprite.set_meta("forest_prop", positions[sprite.position])
				var kind := str(obj.name)
				if kind.begins_with("arvore_") or kind.begins_with("flor_") or kind.begins_with("moita_") or kind.begins_with("planta_") or kind.begins_with("cristal_") or kind.begins_with("dente_") or kind.begins_with("folha_") or kind.begins_with("lotus_"):
					sprite.set_script(preload("res://world/locations/forest_of_life/ambient.gd"))
				parent.add_child(sprite)
				if kind.begins_with("arvore_") or kind.begins_with("cristal_") or kind.begins_with("tronco_") or kind.begins_with("planta_carnivora"):
					var shade := Node2D.new()
					shade.set_script(preload("res://world/locations/forest_of_life/contact_shadow.gd"))
					shade.set("extent", Vector2(clampf(sprite.texture.get_width() * sprite.scale.x * 0.23, 9.0, 75.0), clampf(sprite.texture.get_width() * sprite.scale.x * 0.08, 4.0, 25.0)))
					shade.position = sprite.position
					shade.z_index = -19
					parent.add_child(shade)
					active[key].append(shade)
				if kind == "cachoeira_com_lago_1":
					var water_material := ShaderMaterial.new()
					water_material.shader = preload("res://world/locations/forest_of_life/waterfall.gdshader")
					water_material.set_shader_parameter("water_mask", preload("res://world/locations/forest_of_life/waterfall_mask.png"))
					sprite.material = water_material
					var water_fx := Node2D.new()
					water_fx.set_script(preload("res://world/locations/forest_of_life/waterfall_v8_fx.gd"))
					water_fx.z_index = 4
					sprite.add_child(water_fx)
				if kind.begins_with("arvore_borboletas"):
					for j in range(3):
						var butterfly := Node2D.new()
						butterfly.set_script(preload("res://world/locations/forest_of_life/butterfly.gd"))
						butterfly.position = sprite.position + Vector2(j * 35 - 35, -65)
						parent.add_child(butterfly)
						active[key].append(butterfly)
	for key in active.keys():
		if not wanted.has(key):
			for node in active[key]:
				parent.remove_child(node)
				node.queue_free()
			active.erase(key)

	for key in active:
		for node in active[key]:
			if not node.has_meta("forest_prop"): continue
			var ident: int = node.get_meta("forest_prop")
			if not fallen.has(ident):
				node.rotation = 0.0
				node.modulate = Color.WHITE
				continue
			var f: Array = fallen[ident]
			var progress := 1.0-clampf(float(f[2])/0.8,0.0,1.0)
			var direction := Vector2(float(f[0]),float(f[1]))
			node.rotation = lerp_angle(0.0,direction.angle()+PI/2.0,progress)
			node.modulate = Color(1.0,1.0,1.0,1.0-progress*0.25)
			var fx: Node2D = node.get_node_or_null("FallFX")
			if fx == null and progress < 1.0:
				fx = preload("res://world/locations/forest_of_life/tree_fall_fx.gd").new()
				fx.name = "FallFX"
				node.add_child(fx)
			if fx != null:
				fx.set("progress",progress)
				fx.set("direction",direction)
				fx.queue_redraw()


static func cover(card: int, a: Vector2, b: Vector2) -> bool:
	init_environment()
	var count := maxi(1, ceili(a.distance_to(b)))
	for j in range(count + 1):
		var point := a.lerp(b, float(j) / float(count))
		if not Rect2(Vector2.ZERO, SIZE).has_point(point): continue
		var cell := Vector2i(point / 4.0)
		for ident in env.cells.get(str(cell.y * 1504 + cell.x), []):
			var id := int(ident)
			if fallen.has(id) and float(fallen[id][2]) <= 0.0: continue
			if int(preload("res://combat/rules/attack_database.gd").COSTS.get(card,0)) > 1:
				impact_tree(id, b-a)
			return true
	return false

static func tick_trees(delta: float, players: Array) -> void:
	for ident in fallen:
		var f: Array = fallen[ident]
		if float(f[2]) <= 0.0: continue
		f[2] = maxf(0.0,float(f[2])-delta)
		if float(f[2]) > 0.0: continue
		revision += 1
		var e: Array = trees[ident]
		if int(e[3]) in ROCK_IDS: continue
		var a := Vector2(float(e[0]),float(e[1]))
		var b := a+Vector2(float(f[0]),float(f[1]))*float(e[2])*0.8
		for p in players:
			var pos := Vector2(float(p.x),float(p.y))
			if float(p.energy)>0.0 and pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,a,b)) <= 24.0+prop_radius(e):
				preload("res://combat/status_effects/status_effect_manager.gd").apply(p,"stun",1.5)
				p.dash_left = 0.0
