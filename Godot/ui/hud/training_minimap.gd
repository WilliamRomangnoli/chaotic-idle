extends Control
## Overview of the training terrain; no input capture or combat dependencies.
const LOCATIONS = preload("res://world/locations/location_catalog.gd")
var location_key := "cordac_falls"
var _map_cache: Dictionary = {}
var world_size := Vector2(8192, 8192)
var map_override: Texture2D
var arena_mode := false
var is_pvp := false
const MAP_RECT := Rect2(8, 26, 148, 148)
var player: Vector2 = Vector2.ZERO
var dummy: Vector2 = Vector2.ZERO
var camera_area: Rect2 = Rect2()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = 8
	offset_right = 172
	offset_top = 8
	offset_bottom = 208

func update_positions(p: Vector2, d: Vector2, visible_area: Rect2) -> void:
	player = p
	dummy = d
	camera_area = visible_area
	queue_redraw()

func map_point(p: Vector2) -> Vector2:
	return MAP_RECT.position + (p / world_size).clamp(Vector2.ZERO, Vector2.ONE) * MAP_RECT.size

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, Vector2(164, 200)), Color("e6192424"))
	draw_rect(Rect2(Vector2.ZERO, Vector2(164, 200)), Color("b99c64"), false, 2.0)
	draw_string(font, Vector2(8, 18), "ARENA PVP" if arena_mode else LOCATIONS.title(location_key).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f1d79e"))
	if arena_mode:
		draw_rect(MAP_RECT, Color("354b43"))
		for i in range(1, 8):
			var d := float(i) * MAP_RECT.size.x / 8.0
			draw_line(MAP_RECT.position + Vector2(d, 0), MAP_RECT.position + Vector2(d, MAP_RECT.size.y), Color(1,1,1,0.12))
			draw_line(MAP_RECT.position + Vector2(0, d), MAP_RECT.position + Vector2(MAP_RECT.size.x, d), Color(1,1,1,0.12))
	else:
		if not _map_cache.has(location_key):
			var path := str(LOCATIONS.spec(location_key).get("minimap", ""))
			_map_cache[location_key] = load(path) if not path.is_empty() else null
		var texture: Texture2D = map_override if map_override != null else _map_cache[location_key]
		if texture != null: draw_texture_rect(texture, MAP_RECT, false)
		else: draw_rect(MAP_RECT, Color("354b43"))
	var start := map_point(camera_area.position)
	var end := map_point(camera_area.end)
	draw_rect(Rect2(start, end-start), Color(1,1,1,0.65), false, 1.0)
	draw_circle(map_point(dummy), 4.0, Color.BLACK)
	draw_circle(map_point(dummy), 3.0, Color("ff7765"))
	draw_circle(map_point(player), 5.0, Color.BLACK)
	draw_circle(map_point(player), 3.5, Color("73f5ff"))
	draw_circle(Vector2(12, 185), 3.0, Color("73f5ff"))
	draw_string(font, Vector2(20, 189), "Voce", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	draw_circle(Vector2(83, 185), 3.0, Color("ff7765"))
	draw_string(font, Vector2(91, 189), "Rival" if is_pvp or arena_mode else "Dummy", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
