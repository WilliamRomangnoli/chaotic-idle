extends Sprite2D
static var materials: Dictionary = {}
func _ready() -> void:
	if texture == null: return
	var kind := texture.resource_path.get_file()
	var phase := fposmod(position.x * 0.037 + position.y * 0.021, TAU)
	var bucket := int(phase * 2.0)
	var key := kind + str(bucket)
	if not materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://world/locations/forest_of_life/vegetation.gdshader")
		mat.set_shader_parameter("phase", float(bucket) / 2.0)
		mat.set_shader_parameter("sway", 0.012 if kind.begins_with("arvore_") else 0.027)
		mat.set_shader_parameter("jaw", 1.0 if kind.begins_with("planta_carnivora") else 0.0)
		mat.set_shader_parameter("glow", 1.0 if kind.begins_with("arvore_lanternas") else 0.0)
		mat.set_shader_parameter("magic", 1.0 if kind.begins_with("arvore_espiral") else 0.0)
		mat.set_shader_parameter("crystal", 1.0 if kind.begins_with("cristal_") else 0.0)
		materials[key] = mat
	material = materials[key]
