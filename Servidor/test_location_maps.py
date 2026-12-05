import unittest
from location_maps import allowed, step, select_location
from combat_movement import move_pair
class LocationTests(unittest.TestCase):
    def test_deck(self):
        m=select_location([{'locations':[15]},{'locations':[15]}]); self.assertEqual(m['size'],[4096,4096]); self.assertTrue(all(allowed(*p) for p in m['spawns']))
    def test_obstacles(self):
        for p in [(-1,100),(4096,100),(2048,1455),(2048,100)]: self.assertFalse(allowed(*p))
    def test_motion(self):
        x,y=2048,3955
        self.assertEqual(step(x,y,0,4),(x,y+4))
        self.assertTrue(allowed(*step(x,y,0,500)))
if __name__=='__main__': unittest.main()
