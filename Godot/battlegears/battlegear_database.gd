extends RefCounted
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
const TCG = preload("res://combat/rules/damage_calculator.gd")
const CARDS = {13: "viledriver", 20: "aqua_shield", 21: "cyclance", 22: "diamond_of_vlaric", 23: "dragon_pulse", 24: "elixir_of_tenacity", 25: "whepcrack", 26: "gauntlets_of_might", 27: "liquilizer", 28: "mipedian_cactus", 29: "mowercycle", 30: "mugicians_lyre", 31: "vlaric_shard", 32: "torwegg", 33: "nexus_fuse", 34: "phobia_mask", 35: "riverland_star", 36: "prism_of_vacuity", 37: "pyroblaster", 38: "ring_of_naarin", 39: "staff_of_wisdom", 40: "stone_mail", 41: "talisman_of_the_mandiblor", 42: "torrent_krinth", 43: "orb_of_foresight"}

const DATA = TCG.RULES.gears
static func equipped(_creature: String) -> String:
 return ""
static func damage_bonus(_gear: String, _attack: String) -> float:
 return 0.0
static func icon(id: String) -> Texture2D:
 return load("res://battlegears/"+id+".png") if DATA.has(id) else null
static func consumable(id: String) -> bool:
 var g: Dictionary = DATA.get(id,{})
 return g.has("heal") or g.has("grant") or g.has("mugic") or g.has("damage") or g.has("reduce_power")
static func equip(p: Dictionary) -> void:
 var g: Dictionary = DATA.get(p.battlegear,{})
 p.gear_state = "active" if not str(p.battlegear).is_empty() else "empty"
 p.elements = TCG.profile(p.creature).elements.duplicate()
 p.gear_energy = float(g.get("energy",0)) if TCG.discipline(p,"power") >= float(g.get("power_min",0)) else 0.0
 if TCG.discipline(p,"courage") < float(g.get("courage_min",0)): p.gear_energy = 0.0
 if g.get("no_abilities",false): p["strike_ready"] = false
 p.max_energy += p.gear_energy
 p.energy = p.max_energy
static func sync_intimidate(players: Array) -> void:
 for i in range(2):
  var other: Dictionary = players[1-i]
  players[i]["gear_intimidate"] = DATA.get(other.get("battlegear",""),{}).get("intimidate",{}).duplicate() if other.get("gear_state")=="active" else {}
static func sacrifice(p: Dictionary, target: Dictionary = {}) -> bool:
 if p.get("gear_state") != "active" or p.energy <= 0 or not consumable(p.battlegear): return false
 var g: Dictionary = DATA[p.battlegear]
 if (g.has("damage") or g.has("reduce_power")) and (target.is_empty() or target.energy <= 0): return false
 p["gear_consumed"] = true
 p["gear_restore_energy"] = p.get("gear_energy",0)
 p.gear_state = "destroyed"
 p.max_energy -= p.get("gear_energy",0)
 p.gear_energy = 0.0
 p.energy = minf(p.max_energy,p.energy)
 if g.has("heal"): preload("res://combat/status_effects/effect_executor.gd").execute(p, {"effect":"heal", "amount":g.heal})
 if g.has("grant") and not p.elements.has(g.grant): p.elements.append(g.grant)
 p.mugic = int(p.get("mugic",0))+int(g.get("mugic",0))
 if g.has("damage"): preload("res://combat/status_effects/effect_executor.gd").execute(target, {"effect":"damage", "amount":g.damage})
 if g.has("reduce_power"):
  preload("res://combat/status_effects/effect_executor.gd").execute(target, {"effect":"discipline", "stat":"power", "amount":-float(g.reduce_power)})
 return true
