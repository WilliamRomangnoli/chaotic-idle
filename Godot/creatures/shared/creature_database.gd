extends RefCounted
## Existing combat profiles; printed card energy remains in creature_stats.
const PROFILES = {"MAXXOR": {"courage": 110, "power": 75, "wisdom": 90, "speed": 60, "elements": ["fire", "earth"], "battlegear": "", "tribe": "overworld", "energy": 100, "ability": "heal"}, "FRAFDO": {"courage": 80, "power": 75, "wisdom": 45, "speed": 85, "elements": [], "battlegear": "", "tribe": "overworld", "energy": 100, "ability": "support"}, "CHAOR": {"courage": 100, "power": 85, "wisdom": 60, "speed": 65, "elements": ["fire"], "battlegear": "", "tribe": "underworld", "energy": 100, "ability": "counter"}, "MUDEENU": {"courage": 55, "power": 35, "wisdom": 70, "speed": 30, "elements": [], "battlegear": "", "tribe": "mipedian", "energy": 100, "ability": "first_strike"}, "ODU_BATHAX": {"courage": 55, "power": 60, "wisdom": 50, "speed": 40, "elements": ["earth"], "battlegear": "", "tribe": "danian", "energy": 100, "mandiblor": false, "energy_per_mandiblor": 5, "ability": "mandiblor"}}

const CARD_IDS = {11: "MAXXOR", 12: "FRAFDO", 16: "CHAOR", 18: "MUDEENU", 19: "ODU_BATHAX"}

const VISUALS = {"MAXXOR": {"script": "res://creatures/shared/combat_creature.gd", "portrait": "res://creatures/maxxor/maxxor_sheet.png", "region": [64, 8, 64, 68]}, "FRAFDO": {"script": "res://creatures/frafdo/frafdo.gd", "portrait": "res://creatures/frafdo/frafdo_sheet.png", "region": [0, 512, 192, 128]}, "CHAOR": {"script": "res://creatures/chaor/chaor.gd", "portrait": "res://creatures/chaor/chaor_sheet.png", "region": [57, 5, 78, 78]}, "MUDEENU": {"script": "res://creatures/mudeenu/mudeenu.gd", "portrait": "res://creatures/mudeenu/mudeenu_sheet.png", "region": [96, 10, 64, 64]}, "ODU_BATHAX": {"script": "res://creatures/odu_bathax/odu_bathax.gd", "portrait": "res://creatures/odu_bathax/odu_bathax_sheet.png", "region": [62, 10, 78, 78]}}

static func profile(id: String) -> Dictionary:
	var p: Dictionary = PROFILES.get(id.to_upper(), {}).duplicate(true)
	p["creature"] = id.to_upper()
	return p

static func instantiate(id: String) -> Node2D:
	var spec: Dictionary = VISUALS.get(id.to_upper(), {})
	var path: String = spec.get("script", "res://creatures/shared/combat_creature.gd")
	var script = load(path)
	return script.new() as Node2D

static func portrait(id: String) -> Texture2D:
	if id.to_lower() == "dummy": return preload("res://creatures/shared/dummy.png")
	var spec: Dictionary = VISUALS.get(id.to_upper(), {})
	var custom := "res://creatures/%s/portrait.png" % id.to_lower()
	if ResourceLoader.exists(custom): return load(custom) as Texture2D
	if spec.is_empty(): return null
	var atlas := AtlasTexture.new()
	atlas.atlas = load(str(spec.portrait)) as Texture2D
	var r: Array = spec.region
	atlas.region = Rect2(r[0], r[1], r[2], r[3])
	return atlas
