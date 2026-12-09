import unittest
from pathlib import Path
from card_catalog import DATA, CREATURES, GEAR_CARDS
from tcg_damage import profile, deck_damage
from attack_database import CARDS
from effect_executor import execute
from location_maps import MAPS, allowed
class LibraryTests(unittest.TestCase):
    def test_combinations(self):
        for creature in CREATURES.values():
            self.assertEqual(profile(creature)['battlegear'], '')
            for gear in GEAR_CARDS.values():
                p=profile(creature); p['battlegear']=gear
                for attack in CARDS:
                    self.assertGreaterEqual(deck_damage(p,attack,profile('FRAFDO')),0)
    def test_resources(self):
        root=Path(__file__).resolve().parent.parent/'Godot'
        for spec in DATA['creature_visuals'].values():
            for key in ('script','portrait'):
                self.assertTrue((root/spec[key].removeprefix('res://')).is_file(),spec[key])
        for key,spec in MAPS.items():
            self.assertIn(key,DATA['locations'])
            for field in ('script','minimap','card_art'):
                self.assertTrue((root/spec[field].removeprefix('res://')).is_file())
            self.assertTrue(all(allowed(*p,spec['key']) for p in spec['spawns']))
    def test_effects(self):
        p={'energy':50,'max_energy':100}
        self.assertTrue(execute(p,{'effect':'heal','amount':20}))
        self.assertTrue(execute(p,{'effect':'shield','duration':5,'amount':10}))
        self.assertTrue(execute(p,{'effect':'damage','amount':15}))
        self.assertEqual(p['energy'],65)
        for _ in range(2): self.assertTrue(execute(p,{'effect':'discipline','stat':'speed','amount':-25}))
        self.assertEqual(p['discipline_modifiers']['speed'],-50)
        self.assertFalse(execute(p,{'effect':'unknown'}))
