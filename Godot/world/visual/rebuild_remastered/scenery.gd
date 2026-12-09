extends Node2D
const ATLAS = preload("res://world/visual/rebuild_remastered/original/cordac_props.webp")
const CLIFF = preload("res://world/visual/rebuild_remastered/original/paredoes/parede-reta.png")
func _ready() -> void:
	y_sort_enabled = true
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/visual/rebuild_remastered/props.json"))
	var textures: Dictionary = {}
	var cell := float(ATLAS.get_width()) / 4.0
	for entry in rows:
		var idx := int(entry[3])
		if not textures.has(idx):
			var tex := AtlasTexture.new()
			tex.atlas = ATLAS
			tex.region = Rect2(float(idx % 4)*cell+2, floorf(float(idx)/4.0)*cell+2, cell-4, cell-4)
			tex.filter_clip = true
			textures[idx] = tex
		var width := float(entry[2])
		var prop := Node2D.new()
		prop.position = Vector2(float(entry[0]),float(entry[1]))
		add_child(prop)
		var art := Sprite2D.new()
		art.texture = textures[idx]
		art.scale = Vector2.ONE * width / (cell-4)
		var height_factor := 1.2 if idx in [0,1,2,16,17,18,19,20,25,26,27] else 1.0
		art.scale.y *= height_factor
		art.position.y = -width*0.42*height_factor
		prop.add_child(art)
		if entry[4]:
			var body := StaticBody2D.new()
			var shape := CollisionShape2D.new()
			var circle := CircleShape2D.new()
			circle.radius = maxf(5.0,width*(0.30 if idx in [4,5,7,9,12,14,15] else 0.09))
			shape.shape = circle
			body.add_child(shape)
			prop.add_child(body)
	# The crater interior is non-walkable. Match the sampled terrain contour.
	var barrier := StaticBody2D.new()
	var polygon := CollisionPolygon2D.new()
	var points := PackedVector2Array()
	for i in range(192):
		var a := TAU*float(i)/192.0
		var rough := 13*sin(5*a+0.3)+12*sin(9*a+1.4)+6*sin(19*a-0.8)
		points.append(Vector2(2048+cos(a)*(819.6+rough)/2,1455+sin(a)*(711.6+0.85*rough)/2))
	polygon.polygon = points
	barrier.add_child(polygon)
	add_child(barrier)
