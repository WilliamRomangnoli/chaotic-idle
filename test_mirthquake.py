import unittest
from server import player
from tcg_damage import hit_card, card_damage
class MirthquakeTest(unittest.TestCase):
    def test_earth_loss_and_damage(self):
        p=player('a','MAXXOR',0); t=player('b','FRAFDO',1)
        p.update(elements=['earth','fire'],battlegear='',gear_state='destroyed')
        rule={'base':5,'elements':{'earth':10,'fire':5},'check':['power',0,10]}
        self.assertEqual(card_damage(p,rule,t),30)
        before=t['energy']; hit_card(p,80,t)
        self.assertEqual(t['energy'],before)
        self.assertEqual(p['elements'],['fire'])
        self.assertEqual(card_damage(p,rule,t),20)
        hit_card(p,80,t)
        self.assertEqual(p['elements'],['fire'])
    def test_no_earth(self):
        p=player('a','MAXXOR',0); t=player('b','FRAFDO',1)
        p['elements']=['water']; hit_card(p,80,t)
        self.assertEqual(p['elements'],['water'])
