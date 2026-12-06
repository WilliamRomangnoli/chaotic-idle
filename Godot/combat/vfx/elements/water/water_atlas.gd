extends RefCounted

const SHEETS = {
	"orb": [preload("res://combat/vfx/elements/water/library/projectiles/water_orb.png"), Vector2i(96, 96), 24, 8, 16.0, true],
	"stream": [preload("res://combat/vfx/elements/water/library/waves/water_stream.png"), Vector2i(124, 80), 24, 8, 16.0, true],
	"splash": [preload("res://combat/vfx/elements/water/library/impacts/water_splash.png"), Vector2i(124, 100), 24, 8, 16.0, false],
	"droplets": [preload("res://combat/vfx/elements/water/library/particles/water_droplets.png"), Vector2i(24, 24), 8, 8, 16.0, false],
	"foam": [preload("res://combat/vfx/elements/water/library/particles/water_foam.png"), Vector2i(64, 32), 16, 8, 16.0, false],
	"mist": [preload("res://combat/vfx/elements/water/library/particles/water_mist.png"), Vector2i(64, 48), 16, 8, 16.0, false],
	"bubbles": [preload("res://combat/vfx/elements/water/library/particles/water_bubbles.png"), Vector2i(24, 24), 8, 8, 16.0, true],
	"ripple": [preload("res://combat/vfx/elements/water/library/ground/water_ripple.png"), Vector2i(96, 48), 16, 8, 16.0, false],
	"trail": [preload("res://combat/vfx/elements/water/library/particles/water_trail.png"), Vector2i(96, 48), 24, 8, 16.0, true],
	"puddle": [preload("res://combat/vfx/elements/water/library/ground/water_puddle.png"), Vector2i(96, 48), 16, 8, 16.0, false],
	"vortex": [preload("res://combat/vfx/elements/water/library/waves/water_vortex.png"), Vector2i(96, 96), 24, 8, 16.0, true],
	"wave": [preload("res://combat/vfx/elements/water/library/waves/water_wave.png"), Vector2i(124, 100), 24, 8, 16.0, false],
}

static func paint(canvas: Node2D, key: String, center: Vector2, size: Vector2, phase: float, tint: Color = Color.WHITE) -> void:
	if not SHEETS.has(key): return
	var sheet: Array = SHEETS[key]
	var cell: Vector2i = sheet[1]
	var count: int = sheet[2]
	var cols: int = sheet[3]
	var frame := clampi(int(phase * count), 0, count - 1)
	var source := Rect2(Vector2(frame % cols, floori(float(frame) / cols)) * Vector2(cell), Vector2(cell))
	canvas.draw_texture_rect_region(sheet[0], Rect2(center - size * 0.5, size), source, tint)

static func phase_at(key: String, seconds: float) -> float:
	if not SHEETS.has(key): return 0.0
	var entry: Array = SHEETS[key]
	var phase := maxf(0.0, seconds) * float(entry[4]) / float(entry[2])
	return fmod(phase, 1.0) if entry[5] else clampf(phase, 0.0, 1.0)
