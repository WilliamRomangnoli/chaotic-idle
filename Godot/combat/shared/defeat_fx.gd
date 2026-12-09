extends Node2D
# Local-only visual effect; no gameplay state is changed.
var sprite: Sprite2D
var age: float = 0.0
var particles: Array[Vector4] = []
var shader_material: ShaderMaterial

func _ready() -> void:
	z_index = 21
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(54):
		particles.append(Vector4(rng.randf_range(-36,36), rng.randf_range(-85,-8), rng.randf_range(-35,35), rng.randf_range(0.0,0.55)))
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float dissolve = 0.0;
uniform float blue = 0.0;
void fragment(){
 vec4 tex = COLOR;
 vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / 3.0);
 float noise = fract(sin(dot(cell, vec2(12.9898,78.233))) * 43758.5453);
 float edge = step(noise, dissolve + 0.12);
 tex.rgb = mix(tex.rgb, vec3(0.18,0.72,1.0), blue);
 tex.rgb = mix(tex.rgb, vec3(0.65,0.95,1.0), edge * blue);
 tex.a *= step(dissolve, noise);
 COLOR = tex;
}"""
	shader_material = ShaderMaterial.new()
	shader_material.shader = shader
	sprite.material = shader_material
	sprite.self_modulate = Color.WHITE
	sprite.modulate = Color.WHITE

func _process(delta: float) -> void:
	age += delta
	if not is_instance_valid(sprite):
		queue_free()
		return
	if age < 0.3:
		sprite.rotation = lerpf(0.0, 0.18, clampf(age / 0.3,0.0,1.0))
		sprite.self_modulate = Color(1.0,0.35,0.35).lerp(Color.WHITE, clampf(age / 0.3,0.0,1.0))
	else:
		shader_material.set_shader_parameter("blue", clampf((age-0.3)/0.25,0.0,1.0))
		shader_material.set_shader_parameter("dissolve", clampf((age-0.55)/0.85,0.0,1.0))
	if age >= 1.4: sprite.hide()
	queue_redraw()
	if age >= 1.8: queue_free()

func _draw() -> void:
	if age < 0.3: return
	var t := age - 0.3
	var fade := clampf((1.8-age)/0.45,0.0,1.0)
	var radius := 30.0 + 12.0 * clampf(t,0.0,1.0)
	var ring := Color(0.22,0.75,1.0,fade*0.8)
	var points := PackedVector2Array()
	for i in range(49):
		var angle := TAU * float(i)/48.0
		points.append(Vector2(cos(angle)*radius,sin(angle)*radius*0.35))
	draw_polyline(points,ring,2.0,true)
	for i in particles.size():
		var p: Vector4 = particles[i]
		var life := t-p.w
		if life < 0.0: continue
		var pos := Vector2(p.x+p.z*life,p.y-42.0*life)
		var alpha := fade * clampf(1.0-life/1.4,0.0,1.0)
		var size_px := 3.0 + float(i%3)*2.0
		draw_rect(Rect2(pos-Vector2.ONE*size_px,Vector2.ONE*size_px*2.0),Color(0.1,0.55,1.0,alpha*0.22))
		draw_rect(Rect2(pos,Vector2.ONE*size_px),Color(0.55,0.9,1.0,alpha))
