import unittest
import hive, combat_status as status
class HiveTest(unittest.TestCase):
    def test_optional_and_expiry(self):
        p=dict(energy=100,mugic=2)
        self.assertFalse(hive.call(p,False)); self.assertEqual(p['mugic'],2)
        self.assertTrue(hive.call(p,True)); self.assertEqual(p['mugic'],1)
        status.tick(p,10); self.assertTrue(hive.call(p,True))
        self.assertEqual(len(p['status_effects']),1); self.assertFalse(hive.call(p,True))
        status.tick(p,15); self.assertFalse(hive.active(p))
    def test_no_mugic_or_dead(self):
        for p in (dict(energy=0,mugic=1),dict(energy=100,mugic=0)):
            self.assertFalse(hive.call(p,True)); self.assertFalse(hive.active(p))
