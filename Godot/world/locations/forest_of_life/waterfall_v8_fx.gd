extends Node2D
var elapsed: float = 0.0
var tick: float = 0.0
var mist_texture: Texture2D
func _ready() -> void:
	var image := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(48):
			var d := Vector2(x-23.5,y-23.5).length()/24.0
			image.set_pixel(x,y,Color(0.83,0.94,1.0,pow(maxf(0.0,1.0-d),2.0)))
	mist_texture = ImageTexture.create_from_image(image)
func _process(delta: float) -> void:
	elapsed += delta
	tick += delta
	if tick >= 0.033:
		tick = 0.0
		queue_redraw()
func _draw() -> void:
	# Coordinates in the original 256 x 206 asset, origin at bottom centre.
	var impact := Vector2(-33,-79)
	for j in range(18):
		var f := float(j)
		var u := fposmod(elapsed*0.65+f/18.0,1.0)
		var p := impact+Vector2(sin(f*2.39)*(5.0+u*24.0)+u*8.0,-u*25.0)
		var r := 9.0+u*18.0
		if mist_texture != null:
			draw_texture_rect(mist_texture,Rect2(p-Vector2(r,r*0.65),Vector2(r*2.0,r*1.3)),false,Color(1,1,1,0.48*sin(u*PI)))
	for j in range(22):
		var f := float(j)
		var u := fposmod(elapsed*1.25+f/22.0,1.0)
		var p := impact+Vector2(sin(f*2.39)*u*25.0,-sin(u*PI)*(7.0+fmod(f,9.0)))
		draw_rect(Rect2(p.floor(),Vector2(1.5,2.0)),Color(0.85,0.97,1.0,0.8*(1.0-u)))
	for j in range(4):
		var u := fposmod(elapsed*0.42+float(j)/4.0,1.0)
		draw_set_transform(impact+Vector2(0,7),0.0,Vector2(1.0,0.38))
		draw_arc(Vector2.ZERO,5.0+u*25.0,0.15,PI-0.15,24,Color(0.76,0.94,1.0,0.55*(1.0-u)),0.8,true)
		draw_set_transform(Vector2.ZERO)
