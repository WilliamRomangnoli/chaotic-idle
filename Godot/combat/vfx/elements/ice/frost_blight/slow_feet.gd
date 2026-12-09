extends Node2D
const GROW = preload("res://combat/vfx/elements/ice/library/crystal_growth.png")
const BREAK = preload("res://combat/vfx/elements/ice/library/crystal_break.png")
var active := false
var age := 0.0
var release := 1.0
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 3
func set_frozen(value: bool) -> void:
	if value == active: return
	active = value
	if active: age = 0.0
	else: release = 0.0
func _process(delta: float) -> void:
	age += delta
	if not active: release += delta
	queue_redraw()
func _draw() -> void:
	if not active and release >= 0.65: return
	var opacity := 1.0 if active else 1.0-clampf(release/0.65,0.0,1.0)
	var tex: Texture2D = GROW if active else BREAK
	var frame_id := mini(13,int(age*24.0)) if active else mini(15,int(release*24.0))
	var cell := Vector2(tex.get_width()/8.0,tex.get_height()/2.0)
	var src := Rect2(Vector2(frame_id%8, floori(frame_id/8.0))*cell,cell)
	for i in range(3):
		var p := Vector2((i-1)*15.0, 2.0+float(i%2)*5.0)
		draw_texture_rect_region(tex,Rect2(p-Vector2(19,34),Vector2(38,38)),src,Color(0.86,0.97,1.0,opacity))
	for i in range(8):
		var f := fposmod(age*1.5+float(i)/8.0,1.0)
		var p := Vector2(sin(float(i)*2.4)*23.0,-f*24.0)
		draw_rect(Rect2(p,Vector2(2,2)),Color(0.72,0.94,1.0,opacity*(1.0-f)))
