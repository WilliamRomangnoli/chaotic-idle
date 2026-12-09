extends RefCounted
# Independent landmark sprites. Coordinates and widths from the original Cordac layout.
const ROOT := "res://world/locations/cordac_rebuild/objects/"
const OBJECTS := {
	Vector2i(8, 15): [Vector4(4375, 8015, 418, 19)],
	Vector2i(3, 7): [Vector4(1870, 3700, 410, 17)],
	Vector2i(12, 9): [Vector4(6550, 4730, 418, 18)],
	Vector2i(5, 13): [Vector4(2660, 6790, 416, 19)],
	Vector2i(11, 9): [Vector4(5740, 4750, 420, 20)],
}
static func ensure_ambient(parent: Node2D) -> void:
	parent.y_sort_enabled = true
	if parent.has_node("CordacAmbient"):
		return
	var ambient := CanvasModulate.new()
	ambient.name = "CordacAmbient"
	ambient.color = Color(0.91, 0.92, 0.94)
	parent.add_child(ambient)

static func add_chunk_objects(parent: Node2D, key: Vector2i, nodes: Array) -> void:
	for item in OBJECTS.get(key, []):
		var data: Vector4 = item
		var anchor := Node2D.new()
		anchor.position = Vector2(data.x, data.y)
		var sprite := Sprite2D.new()
		sprite.texture = load(ROOT + "tree_%d.png" % int(data.w)) as Texture2D
		sprite.centered = false
		sprite.position = Vector2(-data.z * 0.5, -data.z * 0.92)
		sprite.scale = Vector2.ONE * data.z / float(sprite.texture.get_width())
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		anchor.add_child(sprite)
		parent.add_child(anchor)
		nodes.append(anchor)
