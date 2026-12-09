extends RefCounted
# V1.7.5: keep baked landmarks until clean terrain layers are available.
static func ensure_ambient(parent: Node2D) -> void:
	parent.y_sort_enabled = true
	if parent.has_node("CordacAmbient"):
		return
	var ambient := CanvasModulate.new()
	ambient.name = "CordacAmbient"
	ambient.color = Color(0.91, 0.92, 0.94)
	parent.add_child(ambient)

static func add_chunk_objects(_parent: Node2D, _key: Vector2i, _nodes: Array) -> void:
	pass
