extends RefCounted
# -1 = automatic, 0 = low, 1 = medium, 2 = high.
static var override_level: int = -1
static func level() -> int:
	if override_level >= 0: return clampi(override_level, 0, 2)
	return 0 if OS.has_feature("web") or OS.has_feature("mobile") else 2
static func trail_cap() -> int:
	return [36, 54, 72][level()]
static func interval() -> float:
	return [0.045, 0.035, 0.025][level()]
static func global_cap() -> int:
	return [144, 270, 432][level()]
static func impact_cap() -> int:
	return [4, 6, 8][level()]
static func expensive() -> bool:
	return level() == 2 and not OS.has_feature("web") and not OS.has_feature("mobile")
