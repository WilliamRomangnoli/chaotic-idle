extends RefCounted
const STORE = preload("res://core/collection/profile_store.gd")
const VALIDATOR = preload("res://core/deck_validator.gd")

static func open_pack(profile: String, quantity: int, free: bool, allowed: bool, closed: bool) -> Dictionary:
	if free:
		quantity = 1
	elif not allowed or closed:
		return {"error": "A loja está fechada ou ainda não foi liberada."}
	if quantity not in [1, 10]:
		return {"error": "Escolha 1 ou 10 pacotes."}
	var data := STORE.load_profile(profile)
	if data.error != OK:
		return {"error": "Falha ao carregar perfil."}
	var cost := 0 if free else (50 if quantity == 1 else 100)
	var item := "pack:free" if free else "coins"
	var debit := 1 if free else cost
	if int(data.items.get(item, 0)) < debit:
		return {"error": "Pacotes ou moedas insuficientes."}
	var pool: Array[int] = []
	for id in range(89):
		if not VALIDATOR.category(id).is_empty():
			pool.append(id)
	if pool.is_empty():
		return {"error": "Catálogo vazio."}
	var cards: Array[int] = []
	for i in range(quantity):
		for j in range(randi_range(5, 7)):
			var id: int = pool.pick_random()
			var count := int(data.cards.get(id, 0)) + 1
			if count > STORE.MAX_COUNT:
				return {"error": "Limite de cartas atingido."}
			data.cards[id] = count
			cards.append(id)
	var remaining := int(data.items[item]) - debit
	if remaining == 0:
		data.items.erase(item)
	else:
		data.items[item] = remaining
	if STORE.save_profile(profile, data) != OK:
		return {"error": "Não foi possível salvar a transação."}
	return {"error": "", "cards": cards, "cost": cost}
