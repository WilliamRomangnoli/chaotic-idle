extends RefCounted
# Biblioteca de progresso local, independente da interface e dos NPCs.
const CATALOG = "res://modes/exploration/quests/catalog.json"
var definitions: Dictionary = {}
var records: Dictionary = {}
var profile_path: String = ""
var last_error: String = ""
var reward_profile := ""
const COLLECTION = preload("res://core/collection/collection_manager.gd")

func setup(profile: String = "local") -> bool:
	reward_profile = profile.strip_edges().to_lower()
	profile_path = "user://quests_v1_" + reward_profile.sha256_text() + ".json"
	var raw = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	if not raw is Array:
		last_error = "Catalogo invalido"
		return false
	definitions.clear()
	for item in raw:
		if not item is Dictionary or not item.has("id") or not item.has("objectives"):
			last_error = "Definicao invalida"
			return false
		definitions[str(item.id)] = item
	records.clear()
	if FileAccess.file_exists(profile_path):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(profile_path))
		if not saved is Dictionary or saved.get("version", 0) != 1 or not saved.get("records") is Dictionary:
			last_error = "Progresso invalido; arquivo preservado"
			profile_path = ""
			return false
		records = saved.records
	_sync_rewards()
	return true

func save_progress() -> bool:
	if profile_path.is_empty():
		return false
	var temp := profile_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		last_error = "Falha ao abrir arquivo de progresso"
		return false
	file.store_string(JSON.stringify({"version": 1, "records": records}))
	file.flush()
	file.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(profile_path))
	if err != OK:
		last_error = "Falha ao salvar progresso: " + str(err)
		return false
	return true

func status(id: String) -> String:
	return str(records.get(id, {}).get("status", "available")) if definitions.has(id) else "unknown"

func can_start(id: String) -> bool:
	if not definitions.has(id) or records.has(id):
		return false
	for requirement in definitions[id].get("requires", []):
		if status(str(requirement)) != "completed":
			return false
	return true

func start(id: String) -> bool:
	if not can_start(id):
		return false
	records[id] = {"status": "active", "counts": {}}
	if not save_progress():
		records.erase(id)
		return false
	return true

func report_event(kind: String, target: String, amount: int = 1) -> bool:
	if amount <= 0:
		return false
	var previous := records.duplicate(true)
	var changed := false
	for id in records.keys():
		if not definitions.has(id) or status(id) != "active":
			continue
		var record: Dictionary = records[id]
		var counts: Dictionary = record.counts
		var ready := true
		for objective in definitions[id].objectives:
			var key := str(objective.id)
			var needed := int(objective.get("count", 1))
			var old := int(counts.get(key, 0))
			if str(objective.type) == kind and str(objective.target) == target:
				counts[key] = mini(needed, old + amount)
				changed = changed or int(counts[key]) != old
			if int(counts.get(key, 0)) < needed:
				ready = false
		if ready:
			record.status = "ready"
			changed = true
	if changed and not save_progress():
		records = previous
		return false
	return changed

func complete(id: String) -> bool:
	if status(id) != "ready":
		return false
	records[id].status = "completed"
	if not save_progress():
		records[id].status = "ready"
		return false
	_sync_rewards()
	return true

func snapshot() -> Dictionary:
	return records.duplicate(true)

# Recompensas declaradas, ainda sem entrega ao inventário. IDs estáveis para integração futura.
func pending_reward_entries() -> Array:
	var result: Array = []
	for id in definitions:
		if status(str(id)) != "completed":
			continue
		var rewards: Array = definitions[id].get("rewards", [])
		for i in range(rewards.size()):
			if rewards[i].get("mode", "") == "external":
				continue
			result.append({"id": str(id) + ":" + str(i), "quest": str(id), "reward": rewards[i].duplicate(true)})
	return result

# Stable receipts allow safe retry after interrupted saves.
func _sync_rewards() -> void:
	for entry in pending_reward_entries():
		var reward: Dictionary = entry.reward
		var kind := str(reward.get("type", ""))
		var items := {}
		var cards := {}
		var count := int(reward.get("count", 1))
		match kind:
			"coins":
				items["coins"] = count
			"free_pack":
				items["pack:free"] = count
			"title", "deckbox_skin":
				items[kind + ":" + str(reward.get("id", ""))] = count
			"card":
				cards[int(reward.get("card_id", -1))] = count
			_:
				continue
		var err := COLLECTION.grant_reward(reward_profile, cards, items, "quest:" + str(entry.id))
		if err != OK and err != ERR_ALREADY_EXISTS:
			push_warning("Recompensa pendente: " + str(entry.id))

# Grant once; deck itself remains session-only.
func receive_starter() -> bool:
	if status("story-professor") not in ["active", "ready"]:
		return false
	var lib = preload("res://core/deck_library.gd")
	var deck: Dictionary = lib.professor_deck()
	if not lib.valid(deck):
		last_error = "Deck inicial invalido."
		return false
	var cards := {}
	var groups: Array = [deck.attacks, deck.locations]
	groups.append_array(deck.categories.values())
	for group in groups:
		for id in group:
			if int(id) >= 0:
				cards[int(id)] = int(cards.get(int(id), 0)) + 1
	var err := COLLECTION.grant_cards(reward_profile, cards, "quest:story-professor:starter")
	if err != OK and err != ERR_ALREADY_EXISTS:
		last_error = "Falha na entrega: " + str(err)
		return false
	lib.add_professor_deck()
	if status("story-professor") == "active":
		report_event("starter_deck", "chosen")
	return status("story-professor") == "ready" and complete("story-professor")
