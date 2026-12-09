extends RefCounted
const CATALOG = preload("res://modes/exploration/idle/idle_catalog.gd")
const INVENTORY = preload("res://core/collection/inventory_manager.gd")
var profile := ""
var activity_id := ""
var elapsed := 0.0
var duration := 0.0
var receipt := ""

func setup(player: String) -> void:
	profile = player.strip_edges().to_lower()

func start(id: String, map_id: String) -> bool:
	if not activity_id.is_empty() or profile.is_empty() or not CATALOG.available(map_id).has(id):
		return false
	activity_id = id
	elapsed = 0.0
	duration = 5.0 if profile == "dev1.0" else float(CATALOG.ACTIVITIES[id].seconds)
	receipt = "idle:" + Crypto.new().generate_random_bytes(16).hex_encode()
	return true

func tick(delta: float) -> void:
	if not activity_id.is_empty():
		elapsed = minf(duration, elapsed + maxf(0.0, delta))

func ready() -> bool:
	return not activity_id.is_empty() and elapsed >= duration

func cancel() -> void:
	activity_id = ""
	elapsed = 0.0
	duration = 0.0
	receipt = ""

func claim() -> int:
	if not ready():
		return ERR_BUSY
	var result := INVENTORY.grant_items(profile, CATALOG.ACTIVITIES[activity_id].items, receipt)
	if result == OK:
		cancel()
	return result
