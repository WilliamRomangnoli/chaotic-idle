import unittest
from combat_geometry import rock_contains, rock_segment

class RockConeTests(unittest.TestCase):
    def test_bands(self):
        self.assertTrue(rock_contains(0,0,1,0,4,320,180))
        self.assertFalse(rock_contains(0,0,1,0,4,320,230))
        self.assertFalse(rock_contains(0,0,1,0,4,351,0))
        self.assertFalse(rock_contains(0,0,1,0,0,-1,0))
        self.assertFalse(rock_contains(0,0,1,0,0,100,0))
    def test_rotated(self):
        self.assertTrue(rock_contains(0,0,0,-1,4,180,-320))
    def test_interception(self):
        self.assertTrue(rock_segment(0,0,1,0,3,(245,-200),(245,200)))
        self.assertFalse(rock_segment(0,0,1,0,3,(245,200),(245,250)))
