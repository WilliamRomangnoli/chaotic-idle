extends Node2D
## Purely cosmetic rain. Ground points remain inside the supplied radius.
signal fragment_landed(point: Vector2, strength: float)
signal finished
const LIB = "res://combat/vfx/elements/ice/library/"
const KEYS = ["hail_small", "hail_medium", "hail_large", "ice_lance"]
var rng := RandomNumberGenerator.new()
var sheets: Array[Texture2D] = []
var drops: Array[Dictionary] = []
var elapsed: float = 0.0
var active: bool = false
var center: Vector2
var radius: float = 80.0
var duration: float = 1.1
var low_quality: bool = false
var depth_nodes: Array[Node2D] = []
var depth_host: Node2D

func _exit_tree() -> void:
	_clear_depth()

func _clear_depth() -> void:
	for node in depth_nodes:
		if is_instance_valid(node):
			node.queue_free()
	depth_nodes.clear()

func begin(point: Vector2, area_radius: float = 80.0, seed_value: int = 42, reduced: bool = false) -> void:
	_clear_depth()
	drops.clear()
	depth_host = null
	var ancestor: Node = get_parent()
	while ancestor != null:
		if ancestor is Node2D and ancestor.y_sort_enabled:
			depth_host = ancestor
			break
		ancestor = ancestor.get_parent()
	sheets.clear()
	for key in KEYS:
		sheets.append(load(LIB + key + ".png") as Texture2D)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	global_position = point
	center = point
	radius = maxf(1.0, area_radius)
	low_quality = reduced
	rng.seed = seed_value
	elapsed = 0.0
	active = true
	var count: int = 32 if reduced else 72
	var phase: float = rng.randf_range(0.0, TAU)
	var order: Array[int] = []
	for i in range(count):
		order.append(i)
	for i in range(count - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = order[i]
		order[i] = order[j]
		order[j] = swap
	for i in range(count):
		var angle: float = phase + float(i) * 2.399963 + rng.randf_range(-0.18, 0.18)
		var radial: float = sqrt((float(i) + rng.randf_range(0.15, 0.85)) / float(count))
		var ground: Vector2 = Vector2.from_angle(angle) * radial * radius
		var height: float = rng.randf_range(100.0, 190.0)
		var speed: float = rng.randf_range(320.0, 580.0)
		var start: float = fposmod((float(order[i]) + rng.randf()) / float(count), 1.0) * duration
		start = duration * (0.5 + 0.5 * sin((start / duration - 0.5) * PI * 0.78))
		var d: Dictionary = {"ground": ground, "height": height, "flight": height / speed, "start": start, "kind": rng.randi_range(0, 3), "size": rng.randf_range(0.55, 1.35), "landed": false, "drift": rng.randf_range(0.48, 0.68)}
		if is_instance_valid(depth_host):
			var node: Node2D = Node2D.new()
			depth_host.add_child(node)
			node.global_position = to_global(ground)
			node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			node.draw.connect(_draw_drop.bind(node, d))
			depth_nodes.append(node)
			d["node"] = node
		drops.append(d)
	queue_redraw()

func _process(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	var pending: bool = false
	for d in drops:
		var t: float = elapsed - float(d.start)
		if t >= float(d.flight):
			if not bool(d.landed):
				d.landed = true
				if is_instance_valid(d.get("node")):
					d.node.queue_free()
					d.erase("node")
				fragment_landed.emit(to_global(d.ground), float(d.size))
		else:
			pending = true
	for node in depth_nodes:
		if is_instance_valid(node):
			node.queue_redraw()
	queue_redraw()
	if not pending:
		active = false
		_clear_depth()
		finished.emit()

func _draw() -> void:
	if not active or is_instance_valid(depth_host):
		return
	for d in drops:
		_draw_drop(self, d)

func _draw_drop(canvas: Node2D, d: Dictionary) -> void:
	if not active or bool(d.landed):
		return
	var t: float = elapsed - float(d.start)
	if t < 0.0:
		return
	var progress: float = clampf(t / float(d.flight), 0.0, 1.0)
	var h: float = float(d.height) * (1.0 - progress * progress)
	var ground: Vector2 = d.ground if canvas == self else Vector2.ZERO
	var p: Vector2 = ground + Vector2(h * float(d.drift), -h)
	var s: float = float(d.size)
	var shadow_size: Vector2 = Vector2(9.0, 3.5) * s * lerpf(1.4, 0.75, progress)
	canvas.draw_set_transform(ground, 0.0, shadow_size)
	canvas.draw_circle(Vector2.ZERO, 1.0, Color(0.04, 0.12, 0.19, lerpf(0.06, 0.32, progress)))
	canvas.draw_set_transform(Vector2.ZERO)
	var idx: int = int(t * 24.0) % 8
	var tex: Texture2D = sheets[int(d.kind)]
	var extent: Vector2 = Vector2(36.0, 36.0) * s
	var tail: Vector2 = Vector2(float(d.drift), -1.0).normalized() * (24.0 + 29.0 * progress) * s
	var visibility: float = smoothstep(0.0, 0.12, progress)
	# Tapered luminous trail, no background texture.
	var segments: int = 3 if low_quality else 6
	for j in range(segments):
		var u: float = float(j) / float(segments)
		var v: float = float(j + 1) / float(segments)
		canvas.draw_line((p + tail * u).round(), (p + tail * v).round(), Color(0.40, 0.83, 1.0, (1.0-u) * 0.32 * visibility), maxf(1.0, 3.0 * s * (1.0-u)))
	canvas.draw_line((p + tail * 0.52).round(), p.round(), Color(0.91, 0.98, 1.0, 0.72 * visibility), maxf(1.0, s))
	if tex != null:
		canvas.draw_texture_rect_region(tex, Rect2(p - extent * 0.5, extent), Rect2(idx * 128, 0, 128, 128))
