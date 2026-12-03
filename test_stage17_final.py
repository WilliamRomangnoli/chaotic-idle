import unittest
from attack_execution import effect_rule
from effect_executor import execute
from server import player
from tcg_damage import hit_card
class Final(unittest.TestCase):
    def test_metadata(self):
        self.assertEqual(effect_rule(10)['check'], ['wisdom',50])
        self.assertEqual(effect_rule(45)['advance'],30)
        self.assertEqual(effect_rule(-1),{})
    def test_permanent(self):
        p=player('a','MAXXOR',0)
        for _ in range(3): self.assertTrue(execute(p,dict(effect='discipline',stat='speed',amount=-25)))
        self.assertEqual(p['discipline_modifiers']['speed'],-75)
    def test_incoming(self):
        p=player('a','MAXXOR',0); p.update(battlegear='stone_mail',gear_state='active')
        self.assertTrue(execute(p,dict(effect='damage',amount=15)))
        self.assertEqual(p['energy'],80)
    def test_shield(self):
        p=player('a','MAXXOR',0)
        self.assertTrue(execute(p,dict(effect='shield',amount=10,duration=2)))
        self.assertTrue(execute(p,dict(effect='damage',amount=15)))
        self.assertEqual(p['energy'],95)
