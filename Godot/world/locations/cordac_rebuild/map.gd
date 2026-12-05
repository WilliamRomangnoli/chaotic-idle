extends RefCounted
const SIZE := Vector2(8192, 8192)
const CHUNK := 512
const DEPTH = preload("res://world/locations/cordac_rebuild/depth_layers.gd")
const ROOT := "res://world/locations/cordac_rebuild/"
const MASK = preload("res://world/locations/cordac_rebuild/walkable.png")
static var walkable: Image = MASK.get_image()
static func allowed(p: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, SIZE).has_point(p): return false
	var q := Vector2i(p / SIZE * Vector2(walkable.get_size()))
	return walkable.get_pixelv(q).r > 0.5
static func step(pos: Vector2, motion: Vector2) -> Vector2:
	var count := maxi(1, ceili(motion.length() / 8.0))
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
	DEPTH.ensure_ambient(parent)
	var center := Vector2i(floori(focus.x / CHUNK), floori(focus.y / CHUNK))
	var wanted := {}
	for y in range(maxi(0, center.y - 2), mini(16, center.y + 3)):
		for x in range(maxi(0, center.x - 2), mini(16, center.x + 3)):
			var key := Vector2i(x, y)
			wanted[key] = true
			if not active.has(key):
				var ground := Sprite2D.new()
				ground.texture = load(ROOT + "chunks/%d_%d.png" % [x,y]) as Texture2D
				ground.centered = false
				ground.position = Vector2(key * CHUNK)
				ground.scale = Vector2(CHUNK, CHUNK) / ground.texture.get_size()
				ground.z_index = -20
				# Subtle warm-neutral ambient grade; does not affect UI or combat.
				ground.self_modulate = Color(0.97, 0.96, 0.92, 1.0)
				ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				parent.add_child(ground)
				active[key] = [ground]
				DEPTH.add_chunk_objects(parent, key, active[key])
	for key in active.keys():
		if not wanted.has(key):
			for node in active[key]:
				parent.remove_child(node)
				node.queue_free()
			active.erase(key)
