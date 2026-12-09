import unittest
from server import player
from tcg_damage import hit_card
class TelekineticBoltTest(unittest.TestCase):
    def test_independent_challenges(self):
        for courage in (14,15):
            for wisdom in (14,15):
                p=player('a','MAXXOR',0); t=player('b','FRAFDO',1)
                for actor in (p,t):
                    actor.update(energy=50,max_energy=100,battlegear='',gear_state='destroyed',discipline_modifiers={},gear_intimidate={})
                p['disciplines']={'courage':50+courage,'wisdom':50+wisdom}
                t['disciplines']={'courage':50,'wisdom':50}
                hit_card(p,79,t)
                self.assertEqual(t['energy'],40-(10 if courage==15 else 0))
                self.assertEqual(p['energy'],50+(10 if wisdom==15 else 0))
