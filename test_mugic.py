import unittest
from server import player, cast_mugic
class MugicTest(unittest.TestCase):
    def test_heal(self):
        p=player('a','MAXXOR',0); p['energy']=50
        self.assertTrue(cast_mugic(p,0)); self.assertEqual((p['energy'],p['mugic']),(70,1))
        self.assertFalse(cast_mugic(p,0)); self.assertEqual((p['energy'],p['mugic']),(70,1))
        p['mugic_slots'][1]='song_of_resurgence'
        self.assertTrue(cast_mugic(p,1)); self.assertEqual((p['energy'],p['mugic']),(90,0))
        self.assertFalse(cast_mugic(p,0))
    def test_restrictions(self):
        p=player('a','FRAFDO',0); self.assertFalse(cast_mugic(p,0))
        p=player('a','MAXXOR',0); self.assertFalse(cast_mugic(p,1)); self.assertFalse(cast_mugic(p,True))
        p['energy']=95; self.assertTrue(cast_mugic(p,0)); self.assertEqual(p['energy'],100)
        p['energy']=0; self.assertFalse(cast_mugic(p,0))
        self.assertEqual(player('a','MAXXOR',0)['mugic'],2)
if __name__=='__main__': unittest.main()
