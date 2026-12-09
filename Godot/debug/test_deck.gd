extends RefCounted
const TITLE = "Teste de Atacks"
const ATTACK = preload("res://combat/rules/attack_database.gd")
static func record() -> Dictionary:
    var ids: Array = ATTACK.CARDS.keys()
    ids.sort()
    return {"name":TITLE,"format":1,"attacks":ids,"categories":{"creature":[11],"battlegear":[13],"mugic":[14]},"locations":[15]}
static func matches(deck: Dictionary) -> bool:
    var forest := record()
    forest.name = TITLE + " - Floresta da Vida"
    forest.locations = [82]
    return deck == record() or deck == forest
