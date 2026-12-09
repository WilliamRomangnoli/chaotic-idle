extends RefCounted
const TILE := 32
const WORLD_ZOOM := 1.0
const ARENA_ZOOM := 0.72
const CREATURE_SCALE := 0.40
## Training target: match Maxxor V2 visible idle height (~106 px * 0.8).
const DUMMY_HEIGHT := 85.0
const HEALTH_WIDTH := 48.0
const SHADOW_RADIUS := 11.0
const GROUND_LAYER := -20
const SHADOW_LAYER := -1
const OBJECT_LAYER := 0
const OVERHEAD_LAYER := 10
static func tile_center(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2.ONE * (TILE * 0.5)
static func health_offset(sprite: Sprite2D) -> Vector2:
	return Vector2(0, sprite.position.y + (sprite.offset.y - sprite.get_rect().size.y * 0.5) * absf(sprite.scale.y) - 5.0)
