import unittest
from server import player, cast_mugic, activate_passive
from deck_validation import validate_deck
from tcg_damage import deck_damage

def deck(creature):
    return validate_deck(dict(name='Test',format=1,attacks=[0,1,2,3,4,5,6,7,8,10],categories=dict(creature=[creature],battlegear=[13],mugic=[14]),locations=[15]))

class EquipmentTest(unittest.TestCase):
    def test_equipment(self):
        a=player('a','MAXXOR',0,deck(11)); b=player('b','FRAFDO',1,deck(12))
        for p in (a,b):
            self.assertEqual(p['battlegear'],'viledriver')
            self.assertEqual(p['mugic_slots'],['song_of_resurgence',None,None])
        self.assertEqual(deck_damage(a,5,b),25)
        self.assertEqual(deck_damage(b,5,a),10)
        self.assertFalse(cast_mugic(b,0))
    def test_shared_pool_and_reset(self):
        a=player('a','MAXXOR',0,deck(11)); a.update(energy=80,max_energy=105)
        self.assertTrue(cast_mugic(a,0)); self.assertEqual(a['energy'],100)
        self.assertFalse(cast_mugic(a,0)); self.assertFalse(cast_mugic(a,1))
        self.assertTrue(activate_passive(a)); self.assertEqual((a['energy'],a['mugic']),(105,0))
        b=player('a','MAXXOR',0,deck(11)); self.assertEqual((b['mugic'],b['mugic_spent']),(2,[False]*3))
