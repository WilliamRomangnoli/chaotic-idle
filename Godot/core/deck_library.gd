extends RefCounted
const PATH = "user://named_decks.cfg"
const ATTACK_DB = preload("res://combat/rules/attack_database.gd")
const COSTS = ATTACK_DB.COSTS
const STARTERS = {"Maxxor Test": [11,14], "Chaor Test": [16,17], "Mudeenu Test": [18,-1], "Odu-Bathax Test": [19,-1]}
const STARTER_ATTACKS = [0,1,2,3,4,5,6,7,8,10]
static func starter(title: String, ids: Array) -> Dictionary:
    return {"name":title,"format":1,"attacks":preload("res://ai/bot_controller.gd").ATTACKS.duplicate() if title == "Odu-Bathax Test" else STARTER_ATTACKS.duplicate(),"categories":{"creature":[ids[0]],"battlegear":[41 if title == "Odu-Bathax Test" else 13],"mugic":[ids[1]]},"locations":[15]}
static func load_config() -> ConfigFile:
    var cfg := ConfigFile.new()
    var err := cfg.load(PATH)
    if err != OK and err != ERR_FILE_NOT_FOUND:
        return cfg
    if cfg.get_value("meta", "starter_tribes_v2", false):
        var saved: Dictionary = cfg.get_value("decks", "1", {})
        if saved.has("Odu-Bathax Test") and saved["Odu-Bathax Test"].get("attacks", []) == STARTER_ATTACKS:
            saved["Odu-Bathax Test"]["attacks"] = preload("res://ai/bot_controller.gd").ATTACKS.duplicate()
            if saved["Odu-Bathax Test"].categories.battlegear == [13]:
                saved["Odu-Bathax Test"].categories.battlegear = [41]
            cfg.set_value("decks", "1", saved)
            cfg.save(PATH)
        return cfg
    var records: Dictionary = cfg.get_value("decks", "1", {})
    if records.has("Frafdo Test"):
        var old: Dictionary = records["Frafdo Test"]
        var original := starter("Frafdo Test", [12,14])
        if old.get("locations", []) == []:
            original["locations"] = []
        if old == original:
            records.erase("Frafdo Test")
    for title in STARTERS:
        if not records.has(title):
            records[title] = starter(title, STARTERS[title])
    for title in STARTERS:
        if records[title].get("locations", []) == []:
            records[title]["locations"] = [15]
    if not cfg.get_value("meta", "canon_migrated", false) and records["Chaor Test"].get("categories", {}).get("mugic", []) == [-1]:
        records["Chaor Test"]["categories"]["mugic"] = [17]
        cfg.set_value("meta", "canon_migrated", true)
    cfg.set_value("decks", "1", records)
    cfg.set_value("meta", "starter_tribes_v2", true)
    if cfg.save(PATH) != OK:
        push_warning("Nao foi possivel salvar decks iniciais")
    return cfg

static func validation_errors(record: Dictionary) -> PackedStringArray:
    return preload("res://core/deck_validator.gd").errors(record)

static func valid(record: Dictionary) -> bool:
    return record.get("format", 0) == 1 and validation_errors(record).is_empty()
