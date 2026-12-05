import unittest
from attack_database import CARDS
from attack_execution import kind
from combat_geometry import blocked
from tcg_damage import card_damage
from server import player
import combat_status as status

class ConsolidationTest(unittest.TestCase):
    def test_catalog_execution(self):
        self.assertTrue(all(kind(i) for i in CARDS))
    def test_new_id_intercepts(self):
        CARDS[999] = dict(CARDS[9])
        try:
            a=(0,0,0,0,1,0,0,0,0); b=(1,999,300,0,-1,0,0,0,0)
            self.assertTrue(blocked(a,[a,b],[],[{'x':0,'y':0},{'x':300,'y':0}],.49,1/30))
        finally: del CARDS[999]
    def test_bonus(self):
        a=player('a','MAXXOR',0); b=player('b','FRAFDO',1)
        a['disciplines']={'power':75}
        self.assertEqual(card_damage(a,{'base':5,'discipline_bonus':[['power',25,2]]},b),11)
    def test_status(self):
        p=player('a','MAXXOR',0); p['max_energy']=100
        status.apply(p,'shield',2,10); self.assertEqual(status.damage(p,15),5)
        status.apply(p,'stun',1); self.assertFalse(status.can_act(p)); self.assertEqual(status.movement_multiplier(p),0)
        status.tick(p,1); self.assertTrue(status.can_act(p))
        status.apply(p,'damage_over_time',2,3); status.tick(p,2); self.assertEqual(p['energy'],89)
    def test_immunity_and_reset(self):
        p=player('a','MAXXOR',0); status.apply(p,'immunity',2,blocked=['root']); self.assertFalse(status.apply(p,'root',1))
        self.assertEqual(player('a','MAXXOR',0)['status_effects'],[])
