extends RefCounted
## Cosmetic profiles, independent of card and creature IDs.
static func profile(element: String) -> Dictionary:
	match element.to_lower():
		"fire": return {"tint": Color(1.0, 0.48, 0.16), "gravity": Vector2(0, -40), "speed": Vector2(20, 75)}
		"earth": return {"tint": Color(0.66, 0.46, 0.26), "gravity": Vector2(0, 65), "speed": Vector2(15, 60)}
		"water": return {"tint": Color(0.25, 0.72, 1.0), "gravity": Vector2(0, 45), "speed": Vector2(20, 70)}
		"air": return {"tint": Color(0.85, 0.94, 1.0), "gravity": Vector2(0, -15), "speed": Vector2(30, 90)}
	return {"tint": Color(0.8, 0.8, 0.8), "gravity": Vector2(0, 20), "speed": Vector2(15, 55)}
