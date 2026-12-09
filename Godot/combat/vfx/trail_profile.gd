extends RefCounted
## Cosmetic profiles; no card IDs or gameplay dependencies.
static func profile(element: String) -> Dictionary:
	match element.to_lower():
		"fire": return {"color": Color(1.0,0.48,0.12), "core": Color(1.0,0.86,0.42), "life": 0.32, "drift": Vector2(0,-18), "spacing": 9.0, "size": 4.0}
		"earth": return {"color": Color(0.55,0.39,0.23), "core": Color(0.78,0.63,0.42), "life": 0.42, "drift": Vector2(0,18), "spacing": 12.0, "size": 4.0}
		"water": return {"color": Color(0.18,0.62,0.92), "core": Color(0.68,0.92,1.0), "life": 0.30, "drift": Vector2(0,15), "spacing": 10.0, "size": 3.0}
		"air": return {"color": Color(0.65,0.82,0.88), "core": Color(0.94,0.98,1.0), "life": 0.25, "drift": Vector2(0,-8), "spacing": 12.0, "size": 3.0}
	return {"color": Color(0.58,0.62,0.72), "core": Color(0.85,0.88,0.94), "life": 0.25, "drift": Vector2.ZERO, "spacing": 12.0, "size": 3.0}
