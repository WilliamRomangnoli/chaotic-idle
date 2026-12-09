extends Node2D
const MAP = preload("res://world/locations/forest_of_life/map.gd")
var last_landed: Array = []
var overlay: Sprite2D
func _ready() -> void:
	z_index = 90
	overlay = Sprite2D.new()
	overlay.centered = false
	overlay.scale = Vector2.ONE * 4.0
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(overlay)
	refresh()
func _process(_delta: float) -> void:
	if not visible: return
	var landed: Array = []
	for ident in MAP.fallen:
		if float(MAP.fallen[ident][2]) <= 0.0: landed.append(ident)
	if landed != last_landed: refresh()
	queue_redraw()
func refresh() -> void:
	last_landed.clear()
	for ident in MAP.fallen:
		if float(MAP.fallen[ident][2]) <= 0.0: last_landed.append(ident)
	var img: Image = preload("res://world/locations/forest_of_life/debug_mask.png").get_image()
	for key in MAP.env.cells:
		var cell := int(key)
		var x := cell % 1504
		var y := floori(float(cell)/1504.0)
		if MAP.allowed(Vector2(x*4+2,y*4+2)):
			img.set_pixel(x,y,Color.TRANSPARENT)
	overlay.texture = ImageTexture.create_from_image(img)
	queue_redraw()
func _draw() -> void:
	for ident in MAP.trees:
		if ident in last_landed: continue
		var e: Array = MAP.trees[ident]
		if MAP.fallen.has(ident):
			var f: Array = MAP.fallen[ident]
			var p := Vector2(float(e[0]),float(e[1]))
			var end := p+Vector2(float(f[0]),float(f[1]))*float(e[2])*0.8
			draw_line(p,end,Color(0.75,0.3,1.0,0.28),2.0*(24.0+MAP.prop_radius(e)),true)
