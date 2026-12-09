import unittest
from server import player
from battlegears import sacrifice
from tcg_damage import hit_card
class WindslashTest(unittest.TestCase):
    def pair(self):
        p=player('a','MAXXOR',0); t=player('b','FRAFDO',1)
        p.update(battlegear='aqua_shield',gear_state='active',gear_energy=5,max_energy=105,energy=50)
        t.update(max_energy=100,energy=100)
        return p,t
    def test_reuse(self):
        p,t=self.pair(); self.assertTrue(sacrifice(p,t)); energy=p['energy']; hit_card(p,77,t)
        self.assertEqual((p['gear_state'],p['max_energy'],p['energy']),('active',105,energy))
        self.assertEqual(t['energy'],95); hit_card(p,77,t); self.assertEqual(p['max_energy'],105)
        self.assertTrue(sacrifice(p,t))
    def test_destroyed(self):
        p,t=self.pair(); p['gear_state']='destroyed'; hit_card(p,77,t); self.assertEqual(p['gear_state'],'destroyed')
