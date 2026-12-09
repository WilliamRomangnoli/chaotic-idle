extends RefCounted
const PATH = "user://named_decks.cfg"
const ATTACK_DB = preload("res://combat/rules/attack_database.gd")
const COSTS = ATTACK_DB.COSTS
const STARTERS = {"Maxxor Test": [11,14], "Chaor Test": [16,17], "Mudeenu Test": [18,-1], "Odu-Bathax Test": [19,-1]}
const STARTER_ATTACKS = [0,1,2,3,4,5,6,7,8,10]
static func starter(title: String, ids: Array) -> Dictionary:
    return {"name":title,"format":1,"attacks":preload("res://ai/bot_controller.gd").ATTACKS.duplicate() if title == "Odu-Bathax Test" else STARTER_ATTACKS.duplicate(),"categories":{"creature":[ids[0]],"battlegear":[41 if title == "Odu-Bathax Test" else 13],"mugic":[ids[1]]},"locations":[15]}
static var session_decks: Dictionary = {}

static func is_dev() -> bool:
    return PlayerSession.player_name.strip_edges() == "DEV1.0"

static func session_key() -> String:
    return PlayerSession.player_name.strip_edges()

static func current_decks() -> Dictionary:
    return session_decks.get(session_key(), {}).duplicate(true)

static func store_decks(candidate: Dictionary) -> void:
    session_decks[session_key()] = candidate.duplicate(true)

static func load_config() -> ConfigFile:
    var cfg := ConfigFile.new()
    var records := current_decks()
    for n in records:
        cfg.set_value("decks", str(n), records[n])
    return cfg

static func dev_cards() -> Dictionary:
    var cards: Dictionary = {}
    var validator = preload("res://core/deck_validator.gd")
    var ids: Array = validator.ATTACK.CARDS.keys()
    ids.append_array(validator.CREATURE.CARD_IDS.keys())
    ids.append_array(validator.GEAR.CARDS.keys())
    ids.append_array(validator.LOCATIONS)
    # Mugic IDs are resolved by the same official validator.
    for mugic in validator.MUGIC.DATA.values():
        ids.append(int(mugic.card_id))
    for id in ids:
        cards[int(id)] = 999
    return cards

static func validation_errors(record: Dictionary) -> PackedStringArray:
    return preload("res://core/deck_validator.gd").errors(record)

static func valid(record: Dictionary) -> bool:
    return record.get("format", 0) == 1 and validation_errors(record).is_empty()
