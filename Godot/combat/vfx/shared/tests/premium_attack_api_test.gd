extends SceneTree
const API = preload("res://combat/vfx/shared/premium_attack_api.gd")
func _initialize() -> void:
	assert(API.frame_at(0.0, 1.0, 16) == 0)
	assert(API.frame_at(1.0, 1.0, 16) == 15)
	assert(API.frame_at(1.0, 1.0, 16, true) == 0)
	assert(API.frame_at(-1.0, 1.0, 0) == 0)
	print("Premium API frame checks passed")
	quit()
