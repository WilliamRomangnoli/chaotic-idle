import unittest, hashlib
from pathlib import Path
from effect_executor import execute
from server import player
from tcg_damage import hit_card

class Stage1717(unittest.TestCase):
    def test_catalog_bytes_unchanged(self):
        expected = {'tcg_rules.json': '8393586cdd3bf4464926bec856557db41bf953b100a09046d249fed99b279ee1', 'card_catalog.json': '94a34b7c0d1dd3b14f9a5b56ce21aa254b4765c142bdc2d1b19ece3e8d7ec1f2'}
        import json
        from attack_database import CARDS
        self.assertEqual(hashlib.sha256(json.dumps([CARDS[i] for i in sorted(CARDS) if i < 52], sort_keys=True).encode()).hexdigest(), '7279c98c1b08affc2bbc30b05993f4cdb1f0ea10928da4e95fde010ca7ea3a7c')
        for name, digest in expected.items():
            self.assertEqual(hashlib.sha256(Path(__file__).with_name(name).read_bytes()).hexdigest(), digest, name)
    def test_defeated_guard(self):
        p=player('a','MAXXOR',0); p['energy']=0
        spec={'effect':'discipline','stat':'power','amount':-25}
        self.assertFalse(execute(p,spec))
        self.assertTrue(execute(p,spec,allow_defeated=True))
        self.assertEqual(p['discipline_modifiers']['power'],-25)
    def test_heal_cap(self):
        p=player('a','MAXXOR',0); p['max_energy']=100; p['energy']=99
        self.assertTrue(execute(p,{'effect':'heal','amount':20}))
        self.assertEqual(p['energy'],p['max_energy'])
