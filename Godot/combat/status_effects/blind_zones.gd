extends RefCounted
const RADIUS := 55.0
const DELAY := 0.90
const HOLD := 10.0
static func add(zones: Array, owner: int, origin: Vector2, direction: Vector2, clock: float) -> void:
	zones.append({"owner":owner,"center":origin+direction*200.0,"start":clock+DELAY})
static func refresh(zones: Array, players: Array, clock: float) -> void:
	for z in zones.duplicate():
		if clock >= float(z.start)+HOLD: zones.erase(z)
	for i in range(players.size()):
		var p: Dictionary = players[i]
		p["blind"] = false
		for z in zones:
			if int(z.owner) != i and clock >= float(z.start) and Vector2(p.x,p.y).distance_to(z.center) <= RADIUS:
				p["blind"] = true
				break
