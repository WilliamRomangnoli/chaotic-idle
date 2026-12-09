extends RefCounted
## Shared local profile storage. Not an authentication or server authority.
const VERSION := 1
const MAX_COUNT := 1000000

static func profile_path(profile: String) -> String:
	return "user://collection_v1_" + profile.strip_edges().to_lower().sha256_text() + ".cfg"

static func load_profile(profile: String) -> Dictionary:
	if profile.strip_edges().is_empty():
		return {"error": ERR_INVALID_PARAMETER}
	var path := profile_path(profile)
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err == ERR_FILE_NOT_FOUND:
		err = cfg.load(path + ".bak")
		if err == ERR_FILE_NOT_FOUND:
			return {"error": OK, "cards": {}, "items": {}, "receipts": {}}
	elif err != OK:
		err = cfg.load(path + ".bak")
	if err != OK:
		return {"error": err}
	if cfg.get_value("meta", "version", 0) != VERSION:
		return {"error": ERR_INVALID_DATA}
	var result := {"error": OK}
	for key in ["cards", "items", "receipts"]:
		var value: Variant = cfg.get_value("data", key, null)
		if not value is Dictionary:
			return {"error": ERR_INVALID_DATA}
		result[key] = value
	for key in ["cards", "items"]:
		for id in result[key]:
			var count: Variant = result[key][id]
			if not count is int or count <= 0 or count > MAX_COUNT:
				return {"error": ERR_INVALID_DATA}
	var normalized := {}
	for id in result.cards:
		if not str(id).is_valid_int():
			return {"error": ERR_INVALID_DATA}
		var numeric_id := int(str(id))
		normalized[numeric_id] = int(normalized.get(numeric_id, 0)) + int(result.cards[id])
	result.cards = normalized
	return result

static func save_profile(profile: String, data: Dictionary) -> int:
	var path := profile_path(profile)
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	for key in ["cards", "items", "receipts"]:
		cfg.set_value("data", key, data[key])
	var err := cfg.save(path + ".tmp")
	if err != OK:
		return err
	# Keep the previous valid file as recovery copy.
	if FileAccess.file_exists(path):
		var old := ConfigFile.new()
		if old.load(path) == OK:
			err = DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
			if err != OK:
				return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

static func grant(profile: String, cards: Dictionary, items: Dictionary, receipt: String) -> int:
	if receipt.strip_edges().is_empty() or (cards.is_empty() and items.is_empty()):
		return ERR_INVALID_PARAMETER
	var data := load_profile(profile)
	if data.error != OK:
		return int(data.error)
	if data.receipts.has(receipt):
		return ERR_ALREADY_EXISTS
	for key in ["cards", "items"]:
		var additions: Dictionary = cards if key == "cards" else items
		for id in additions:
			var amount: Variant = additions[id]
			if not amount is int or amount <= 0 or amount > MAX_COUNT:
				return ERR_INVALID_PARAMETER
			var next: int = int(data[key].get(id, 0)) + amount
			if next > MAX_COUNT:
				return ERR_INVALID_PARAMETER
			data[key][id] = next
	data.receipts[receipt] = true
	return save_profile(profile, data)

# Recover a previously recorded scan receipt only when its card is missing.
static func repair_scan_receipt(profile: String, card_id: int, receipt: String) -> int:
	if not receipt.begins_with("scan:"):
		return ERR_INVALID_PARAMETER
	var data := load_profile(profile)
	if data.error != OK:
		return int(data.error)
	if not data.receipts.has(receipt):
		return ERR_DOES_NOT_EXIST
	if int(data.cards.get(card_id, 0)) > 0:
		return OK
	data.cards[card_id] = 1
	return save_profile(profile, data)
