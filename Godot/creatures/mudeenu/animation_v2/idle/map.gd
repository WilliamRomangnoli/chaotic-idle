extends RefCounted
const SIZE := Vector2(6016, 3328)
const CHUNK := 512
const ROOT := "res://world/locations/forest_of_life/"
const MASK = preload("res://world/locations/forest_of_life/walkable.png")
static var walkable: Image = MASK.get_image()
static var objects: Dictionary = {}
static func allowed(p: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, SIZE).has_point(p): return false
	return walkable.get_pixelv(Vector2i(p / 4.0)).r > 0.5
static func step(pos: Vector2, motion: Vector2) -> Vector2:
	var count := maxi(1, ceili(motion.length() / 4.0))
	var delta := motion / float(count)
	for i in range(count):
		if allowed(pos + delta):
			pos += delta
		else:
			if allowed(pos + Vector2(delta.x, 0)): pos.x += delta.x
			if allowed(pos + Vector2(0, delta.y)): pos.y += delta.y
	return pos
static func make_tileset() -> TileSet:
	return TileSet.new()
static func update_chunks(parent: Node2D, active: Dictionary, focus: Vector2, _tileset: TileSet) -> void:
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
			var air := Node2D.new()
			air.set_script(preload("res://world/locations/forest_of_life/polish_fx.gd"))
			air.position = ground.position
			air.z_index = 3
			parent.add_child(air)
			active[key].append(air)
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
				var kind := str(obj.name)
				if kind.begins_with("arvore_") or kind.begins_with("flor_") or kind.begins_with("moita_") or kind.begins_with("planta_"):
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
