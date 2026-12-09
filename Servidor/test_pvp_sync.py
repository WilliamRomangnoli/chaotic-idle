import unittest
from combat_geometry import blocked, vine_contains
from server import player, cast_mugic, activate_passive
from tcg_damage import hit_card, deck_damage
class SyncTest(unittest.TestCase):
    def test_barrier(self):
        p=[{'x':0,'y':0},{'x':300,'y':0}]
        a=(0,0,0,0,1,0,0,0,0); b=(1,44,300,0,-1,0,0,0,150)
        self.assertTrue(blocked(a,[a,b],[],p,.625,1/30))
        self.assertFalse(blocked(a,[a],[],p,.625,1/30))
        self.assertTrue(vine_contains(0,0,1,0,100,100,80))
        self.assertFalse(vine_contains(0,0,1,0,100,140,0))
    def test_directional(self):
        p=[{'x':0,'y':0},{'x':300,'y':0}]
        a=(0,0,0,0,1,0,0,0,0); b=(1,9,300,0,-1,0,0,0,0)
        self.assertTrue(blocked(a,[a,b],[],p,.49,1/30))
    def test_fraction(self):
        a=player('a','MAXXOR',0); b=player('b','FRAFDO',1); b['energy']=1000
        d=deck_damage(a,49,b)
        for i in range(4): hit_card(a,49,b,20 if i==0 else 0,fraction=.25)
        self.assertAlmostEqual(b['energy'],1000-d-20)
    def test_reset(self):
        a=player('a','MAXXOR',0); a['energy']=50; self.assertTrue(cast_mugic(a,0)); a['discipline_modifiers']['speed']=-25
        b=player('a','MAXXOR',0); self.assertEqual(b['discipline_modifiers'],{}); self.assertFalse(any(b['mugic_spent']))
    def test_disabled_passive(self):
        a=player('a','MAXXOR',0); a['battlegear']='stone_mail'; a['gear_state']='active'
        self.assertFalse(activate_passive(a))
