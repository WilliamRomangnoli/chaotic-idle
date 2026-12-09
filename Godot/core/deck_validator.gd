extends RefCounted
## Local deck rules. Multiplayer admission remains limited to 1v1.
const ATTACK = preload("res://combat/rules/attack_database.gd")
const CREATURE = preload("res://creatures/shared/creature_database.gd")
const GEAR = preload("res://battlegears/battlegear_database.gd")
const MUGIC = preload("res://mugics/mugic_database.gd")
const RULES = {1: [1, 10, 1, 1, 10], 3: [3, 20, 3, 5, 20], 6: [6, 20, 6, 10, 20]}

const LOCATIONS = [15, 82, 83, 84, 85, 86, 87, 88]

static func category(id: int) -> String:
    if ATTACK.CARDS.has(id): return "attack"
    if CREATURE.CARD_IDS.has(id): return "creature"
    if GEAR.CARDS.has(id): return "battlegear"
    if not MUGIC.from_card_id(id).is_empty(): return "mugic"
    if id in LOCATIONS: return "location"
    return ""

static func copy_limit(id: int) -> int:
    if ATTACK.CARDS.has(id): return int(ATTACK.CARDS[id].get("max_copies", 2))
    return 1 if id in [11,16,18] else 2

static func category_valid(cards: Array, kind: String, draft: bool = true) -> bool:
    for id in cards:
        if not id is int: return false
        if id == -1 and (draft or kind == "mugic"): continue
        if category(id) != kind or cards.count(id) > copy_limit(id): return false
    if kind == "creature" and 16 in cards and (11 in cards or 12 in cards): return false
    return true

static func attacks_valid(cards: Array, format: int, draft: bool = true) -> bool:
    if not RULES.has(format) or cards.size() != RULES[format][1]: return false
    if not category_valid(cards, "attack", draft): return false
    var total := 0
    for id in cards:
        total += int(ATTACK.COSTS.get(id, 0))
    return total <= RULES[format][4]

static func errors(record: Dictionary) -> PackedStringArray:
    var result := PackedStringArray()
    var format = record.get("format", 0)
    if not format is int or not RULES.has(format):
        result.append("Formato invalido.")
        return result
    var name = record.get("name", "")
    if not name is String or name.strip_edges().is_empty() or name.length() > 100:
        result.append("Nome de deck invalido.")
    var attacks = record.get("attacks", [])
    if not attacks is Array or not attacks_valid(attacks, format, false):
        result.append("Ataques incompletos, invalidos ou acima dos Build Points.")
    var cats = record.get("categories", {})
    if not cats is Dictionary or cats.size() != 3 or not cats.has("creature") or not cats.has("battlegear") or not cats.has("mugic"):
        result.append("Categorias invalidas.")
        return result
    for kind in ["creature", "battlegear", "mugic", "location"]:
        var cards = record.get("locations", []) if kind == "location" else cats.get(kind, [])
        var count: int = RULES[format][3] if kind == "location" else format
        if not cards is Array or cards.size() != count or not category_valid(cards, kind, false):
            result.append("Categoria incompleta ou invalida: " + kind)
    var creatures = cats.get("creature", [])
    var mugics = cats.get("mugic", [])
    if creatures is Array and mugics is Array and category_valid(creatures, "creature", false) and category_valid(mugics, "mugic", false):
        for id in mugics:
            if id == -1: continue
            var compatible := false
            for creature_id in creatures:
                var profile := CREATURE.profile(CREATURE.CARD_IDS[creature_id])
                if MUGIC.compatible(MUGIC.from_card_id(id), str(profile.get("tribe", ""))):
                    compatible = true
                    break
            if not compatible: result.append("Mugic sem criatura de tribo compativel: " + str(id))
    return result
