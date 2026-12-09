extends RefCounted
const COLLECTION = preload("res://core/collection/collection_manager.gd")
const STORE = preload("res://core/collection/profile_store.gd")

static func load_inventory(profile: String) -> Dictionary:
	var data := STORE.load_profile(profile)
	return {"error": data.error, "items": data.get("items", {})}

static func quantity(profile: String, item_id: String) -> int:
	var result := load_inventory(profile)
	return int(result.items.get(item_id, 0)) if result.error == OK else -1

static func grant_items(profile: String, items: Dictionary, receipt: String) -> int:
	return COLLECTION.grant_reward(profile, {}, items, receipt)
