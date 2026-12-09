extends RefCounted
const COLLECTION = preload("res://core/collection/collection_manager.gd")
const STORE = preload("res://core/collection/profile_store.gd")
const CREATURE = preload("res://creatures/shared/creature_database.gd")
var profile := ""
var path := ""
const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var code := ""
var activated := false
var valid := true
var scans: Dictionary = {}

func setup(player: String) -> void:
	profile = player.strip_edges().to_lower()
	path = "user://scanner_v1_" + profile.sha256_text() + ".json"
	scans.clear()
	code = ""
	activated = true
	valid = not profile.is_empty()
	if not valid:
		return
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("version") != 1 or not data.get("code") is String or not data.get("activated") is bool:
		valid = false
		return
	if data.has("scans") and not data.scans is Dictionary:
		valid = false
		return
	scans = data.get("scans", {})
	code = data.code
	activated = true
	for id in scans:
		_grant_scan(str(id))

func save_state() -> bool:
	if not valid:
		return false
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": 1, "code": code, "activated": activated, "scans": scans}))
	f.flush()
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path)) == OK

func issue() -> bool:
	if not valid:
		return false
	if not code.is_empty():
		return true
	code = "A" + str(randi_range(2, 9))
	for i in range(10):
		code += ALPHABET[randi_range(0, ALPHABET.length() - 1)]
	if not save_state():
		code = ""
		return false
	return true

func activate(value: String) -> String:
	if not valid:
		return "Salvamento inválido; arquivo preservado."
	if code.is_empty():
		return "Você ainda não recebeu um código."
	if value.to_upper().replace(" ", "").replace("-", "") != code:
		return "Código incorreto."
	activated = true
	if not save_state():
		activated = false
		return "Não foi possível salvar."
	return ""

func _grant_scan(id: String) -> String:
	var record: Dictionary = scans[id]
	var card_id := int(record.get("card_id", -1))
	if card_id < 0:
		for candidate in CREATURE.CARD_IDS:
			if str(CREATURE.CARD_IDS[candidate]) == str(record.get("creature", "")).to_upper():
				card_id = int(candidate)
				break
	if COLLECTION.category(card_id) != "creature":
		return "Carta oficial inválida."
	var receipt := "scan:" + str(record.get("code", ""))
	if receipt.length() <= 5:
		return "Scan sem código válido: " + id
	var err := COLLECTION.grant_cards(profile, {card_id: 1}, receipt)
	if err == ERR_ALREADY_EXISTS and COLLECTION.quantity(profile, card_id) == 0:
		err = STORE.repair_scan_receipt(profile, card_id, receipt)
	if err != OK and err != ERR_ALREADY_EXISTS:
		return "Falha ao entregar ID %d: %s (%d)" % [card_id, error_string(err), err]
	var amount := COLLECTION.quantity(profile, card_id)
	if amount < 1:
		return "ID %d não encontrado após salvar (quantidade %d)." % [card_id, amount]
	return ""

func sync_collection() -> String:
	if not valid:
		return "Perfil do scanner inválido."
	var errors := PackedStringArray()
	for id in scans:
		var error := _grant_scan(str(id))
		if not error.is_empty():
			errors.append(error)
	return "; ".join(errors)

func register_scan(target: Dictionary) -> String:
	if not valid:
		return "Scanner indisponível."
	var id := str(target.get("id", ""))
	if id.is_empty():
		return "Alvo inválido."
	if scans.has(id):
		return _grant_scan(id)
	var card_id := int(target.get("card_id", -1))
	for candidate in CREATURE.CARD_IDS:
		if str(CREATURE.CARD_IDS[candidate]) == str(target.get("name", "")).to_upper():
			card_id = int(candidate)
			break
	if COLLECTION.category(card_id) != "creature":
		return "Criatura sem carta oficial."
	var unique := Crypto.new().generate_random_bytes(16).hex_encode().to_upper()
	scans[id] = {"id": id, "creature": str(target.name), "map": str(target.map), "code": unique, "card_id": card_id}
	if not save_state():
		scans.erase(id)
		return "Falha ao salvar scan."
	return _grant_scan(id)
