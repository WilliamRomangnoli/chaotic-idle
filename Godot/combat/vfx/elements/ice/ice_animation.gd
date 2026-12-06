extends Sprite2D
## Reusable atlas player. Position is the visual anchor.
const LIB = "res://combat/vfx/elements/ice/library/"
var elapsed: float = 0.0
var count: int = 1
var fps: float = 24.0
var looping: bool = false
var playing: bool = false

func play_sheet(key: String, frame_count: int, loop: bool = false) -> void:
	texture = load(LIB + key + ".png") as Texture2D
	if texture == null:
		push_warning("Missing ice sheet: " + key)
		return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = 8
	vframes = int(ceil(float(frame_count) / 8.0))
	count = frame_count
	looping = loop
	elapsed = 0.0
	frame = 0
	playing = true
	show()

func _process(delta: float) -> void:
	if not playing:
		return
	elapsed += delta
	var index: int = int(elapsed * fps)
	if looping:
		frame = index % count
	elif index >= count:
		playing = false
		hide()
	else:
		frame = index
