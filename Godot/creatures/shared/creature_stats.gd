extends RefCounted

const DATA = {"odu_bathax": {"name": "ODU-BATHAX", "tribe": "Danian Warrior", "energy": 100, "courage": 55, "power": 60, "wisdom": 50, "speed": 40, "mugic": 1, "elements": ["earth"]}, "mudeenu": {"name": "PRINCE MUDEENU", "tribe": "Mipedian Royal", "energy": 100, "courage": 55, "power": 35, "wisdom": 70, "speed": 30, "mugic": 1, "elements": []}, "chaor": {"name": "CHAOR", "tribe": "UnderWorld Conqueror Warrior", "energy": 100, "courage": 100, "power": 85, "wisdom": 60, "speed": 65, "mugic": 3, "elements": ["fire"]}, "maxxor": {"name": "MAXXOR", "tribe": "OverWorld Hero", "energy": 65, "courage": 110, "power": 75, "wisdom": 90, "speed": 60, "mugic": 2, "elements": ["fire", "earth"]}, "frafdo": {"name": "FRAFDO", "tribe": "OverWorld Guardian", "energy": 35, "courage": 80, "power": 75, "wisdom": 45, "speed": 85, "mugic": 0, "elements": []}}

static func get_creature(id: String) -> Dictionary:
 var result: Dictionary = DATA.get(id.to_lower(), {}).duplicate(true)
 if not result.is_empty():
  var rules = preload("res://combat/rules/damage_calculator.gd")
  var p: Dictionary = rules.profile(id)
  for key in ["courage", "power", "wisdom", "speed", "elements"]:
   result[key] = p[key]
 return result
