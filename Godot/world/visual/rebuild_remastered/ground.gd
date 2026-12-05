extends Node2D
const SIDE := 128
const TILE := 32
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ground := TileMapLayer.new()
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(TILE,TILE)
	for cy in range(4):
		for cx in range(4):
			var source := TileSetAtlasSource.new()
			source.texture = load("res://world/visual/rebuild_remastered/ground_%d_%d.png" % [cx,cy]) as Texture2D
			source.texture_region_size = Vector2i(TILE,TILE)
			for y in range(32):
				for x in range(32):
					source.create_tile(Vector2i(x,y))
			var sid := tiles.add_source(source)
			ground.tile_set = tiles
			for y in range(32):
				for x in range(32):
					ground.set_cell(Vector2i(cx*32+x,cy*32+y),sid,Vector2i(x,y))
	ground.z_index = -20
	add_child(ground)
