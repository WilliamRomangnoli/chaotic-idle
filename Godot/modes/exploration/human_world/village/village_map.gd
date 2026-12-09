extends RefCounted
# Vila Aurora: cenário exportado original, adaptado à interface de mapas.
var ROOT: String
const SCALE := 2.0
var SIZE := Vector2(1536, 1024)
var mask: Image
var initialized := false
var data: Dictionary

func _init(area: String = "village") -> void:
	ROOT = "res://modes/exploration/human_world/" + area + "/"
	data = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "cena.json"))
	SIZE = Vector2(float(data.largura), float(data.altura)) * SCALE
	var texture: Texture2D = load(ROOT + "colisao.png")
	mask = texture.get_image()
	if mask.is_compressed():
		mask.decompress()

func reset_trees() -> void:
	pass

func make_tileset() -> TileSet:
	return null

func in_abyss(_p: Vector2) -> bool:
	return false

func _free(p: Vector2) -> bool:
	for offset in [Vector2.ZERO, Vector2(-6, 0), Vector2(6, 0), Vector2(0, -4), Vector2(0, 4)]:
		var q := Vector2i((p + offset) / SCALE)
		if not Rect2i(Vector2i.ZERO, mask.get_size()).has_point(q):
			return false
		if mask.get_pixelv(q).r <= 0.5:
			return false
	return true

func step(p: Vector2, motion: Vector2) -> Vector2:
	var count := maxi(1, ceili(motion.length() / 2.0))
	var d := motion / count
	for i in range(count):
		if _free(p + Vector2(d.x, 0)):
			p.x += d.x
		if _free(p + Vector2(0, d.y)):
			p.y += d.y
	return p

func _piece(world: Node2D, entry: Dictionary, ground: bool) -> void:
	var tex: Texture2D = load(ROOT + str(entry.imagem))
	var size := Vector2(float(entry.largura), float(entry.altura)) * SCALE
	var top := Vector2(float(entry.x), float(entry.y)) * SCALE
	var anchor := Vector2(top.x + size.x / 2.0, float(entry.get("profundidade", 0.0)) * SCALE)
	var root := Node2D.new()
	root.position = anchor
	if ground:
		root.z_index = -20
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.position = top - anchor
	sprite.scale = size / tex.get_size()
	root.add_child(sprite)
	world.add_child(root)

func update_chunks(world: Node2D, _active: Dictionary, _pos: Vector2, _tileset: TileSet) -> void:
	if initialized:
		return
	initialized = true
	_piece(world, data.chao, true)
	for entry in data.pecas:
		_piece(world, entry, false)
