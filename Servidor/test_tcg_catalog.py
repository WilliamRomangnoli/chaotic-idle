import json, unittest
from pathlib import Path
from tcg_damage import RULES
class CatalogTest(unittest.TestCase):
    def test_godot_catalog(self):
        path=Path(__file__).resolve().parents[1]/'Godot/combat/rules/damage_calculator.gd'
        if not path.exists(): self.skipTest('Godot not included in server-only deployment')
        line=next(x for x in path.read_text().splitlines() if x.startswith('const RULES = '))
        profile_path=path.parents[2]/"creatures/shared/creature_database.gd"
        profile=next(x for x in profile_path.read_text().splitlines() if x.startswith("const PROFILES = "))
        self.assertEqual(json.loads(line.split(" = ",1)[1].replace("CREATURES.PROFILES",profile.split(" = ",1)[1])),RULES)
