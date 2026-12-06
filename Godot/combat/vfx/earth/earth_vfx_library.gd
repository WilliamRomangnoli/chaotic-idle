extends RefCounted

const STONES = preload("res://combat/vfx/elements/earth/rock_wave_v2/stones.png")
static var _frames: Dictionary = {}

static func stone_frame(variant: int, frame: int) -> AtlasTexture:
	var key := clampi(variant, 0, 11) * 12 + clampi(frame, 0, 11)
	if not _frames.has(key):
		var tex := AtlasTexture.new()
		tex.atlas = STONES
		tex.region = Rect2((key % 12) * 48, floori(float(key) / 12.0) * 64, 48, 64)
		tex.filter_clip = true
		_frames[key] = tex
	return _frames[key] as AtlasTexture

static func particle_quality(active: int, requested: int) -> int:
	var limit := 24 if OS.has_feature("web") or OS.has_feature("mobile") else 48
	return 0 if active >= limit else clampi(requested, 0, 2)
