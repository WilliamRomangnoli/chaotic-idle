extends RefCounted
const PATH = "user://vfx_quality.cfg"
static var mode: String = "auto"
static var adaptive_low: bool = false
static var loaded: bool = false
static func initialize() -> void:
	if loaded: return
	loaded = true
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		var saved := str(config.get_value("vfx", "mode", "auto"))
		if saved in ["auto", "low", "medium", "high"]: mode = saved
static func set_quality(value: String) -> bool:
	initialize()
	if value not in ["auto", "low", "medium", "high"]: return false
	mode = value
	var config := ConfigFile.new()
	config.set_value("vfx", "mode", mode)
	return config.save(PATH) == OK
static func level() -> int:
	initialize()
	match mode:
		"low": return 0
		"medium": return 1
		"high": return 2
	return 0 if adaptive_low or OS.has_feature("web") or OS.has_feature("mobile") else 2
static func budget(low: int, medium: int, high: int) -> int:
	return [low, medium, high][level()]
static func on_screen(node: Node2D, margin: float = 160.0) -> bool:
	return node.get_viewport_rect().grow(margin).has_point(node.get_global_transform_with_canvas().origin)
