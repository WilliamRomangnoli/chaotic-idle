"""Run from any directory: python Servidor/generate_card_catalog.py [--check]."""
import json, re, sys, subprocess
from pathlib import Path
from card_catalog import DATA, VERSION, ROOT
G = ROOT.parent / 'Godot'
rules = json.loads((ROOT/'tcg_rules.json').read_text())
def gd(v, numeric=False):
    s=json.dumps(v,ensure_ascii=False,separators=(', ', ': '))
    return re.sub(r'"(\d+)":',r'\1:',s) if numeric else s
outputs={
 'world/locations/location_catalog.gd': {'MAPS':gd(DATA['location_maps'],True), 'PENDING_MAPS':gd(DATA.get('pending_location_maps',{}),True)},
 'creatures/shared/creature_database.gd': {'PROFILES':gd(rules['creatures']), 'CARD_IDS':gd(DATA['creature_ids'],True), 'VISUALS':gd(DATA['creature_visuals'])},
 'creatures/shared/creature_stats.gd': {'DATA':gd(DATA['creature_stats'])},
 'battlegears/battlegear_database.gd': {'CARDS':gd(DATA['gear_ids'],True)},
 'mugics/mugic_database.gd': {'DATA':gd(DATA['mugics'])},
 'core/deck_validator.gd': {'RULES':gd(DATA['deck_rules'],True),'LOCATIONS':gd(DATA['locations'])},
 'combat/rules/damage_calculator.gd': {'RULES':gd(rules).replace(gd(rules['creatures']),'CREATURES.PROFILES',1)},
}
for file, constants in outputs.items():
    path=G/file; old=path.read_text(); new=old
    for name,value in constants.items():
        pattern=r'^const '+name+r'\s*:?= .*?(?=\n(?:const |static func |func |#)|\Z)'
        new,n=re.subn(pattern,lambda m:'const '+name+' = '+value+'\n',new, count=1,flags=re.M|re.S)
        if n!=1: raise ValueError((file,name))
    if '--check' in sys.argv:
        if old!=new: raise SystemExit('Outdated: '+file)
    else: path.write_text(new)
path=G/'core/catalog_version.gd'; value='extends RefCounted\nconst VERSION = "'+VERSION+'"\n'
if '--check' in sys.argv:
    if path.read_text()!=value: raise SystemExit('Outdated version')
else: path.write_text(value)

subprocess.run([sys.executable, str(ROOT.parent / "tools/generate_attack_database.py"), *(["--check"] if "--check" in sys.argv else [])], check=True)
