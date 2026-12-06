extends RefCounted
const ROOT = "res://combat/vfx/elements/air/library/"
const FRAMES = {"air_formation": 8, "air_growth": 8, "air_tornado_body": 32, "air_tornado_crest": 32, "air_tornado_base": 24, "air_spiral": 24, "air_turbulence": 24, "air_dust": 16, "air_debris": 16, "air_fire_spiral": 32, "air_embers": 16, "air_trail": 16, "air_impact": 24, "air_collapse": 16, "air_dissipation": 16}
static func sprite_for(key: String) -> Sprite2D:
	var s := Sprite2D.new()
	if not FRAMES.has(key):
		return s
	s.texture = load(ROOT + key + ".png") as Texture2D
	s.hframes = 8
	s.vframes = ceili(float(FRAMES[key])/8.0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.position = Vector2(-128,-210)
	return s
