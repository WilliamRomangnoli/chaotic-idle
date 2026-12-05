import unittest
from location_maps import allowed, step, select_location
from combat_movement import move_pair
class LocationTests(unittest.TestCase):
    def test_deck(self):
        m = select_location([{"locations":[15]}, {"locations":[15]}])
        self.assertEqual(m["key"], "cordac_falls")
        self.assertTrue(all(allowed(*p) for p in m["spawns"]))
    def test_mask(self):
        self.assertFalse(allowed(-1, 7700))
        self.assertFalse(allowed(4096, 2910))
        self.assertEqual(step(3856,7700,4,0),(3860,7700))
    def test_movement(self):
        p=[dict(x=3856,y=7700),dict(x=4336,y=7700)]
        move_pair(p,[(20,0),(-20,0)],0,"cordac_falls")
        self.assertAlmostEqual(p[0]["x"],3876)
        self.assertAlmostEqual(p[1]["x"],4316)
if __name__ == '__main__': unittest.main()
