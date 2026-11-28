extends RefCounted
class_name CreatureStats

const DATA = {
 "maxxor": {"name":"MAXXOR", "tribe":"OverWorld Hero", "energy":65, "courage":110, "power":75, "wisdom":90, "speed":60, "mugic":2, "elements":["fire","earth"]},
 "frafdo": {"name":"FRAFDO", "tribe":"OverWorld Guardian", "energy":35, "courage":80, "power":75, "wisdom":45, "speed":85, "mugic":0, "elements":[]}
}
static func get_creature(id: String) -> Dictionary:
 return DATA.get(id.to_lower(), {}).duplicate(true)
